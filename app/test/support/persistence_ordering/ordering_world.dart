import 'dart:async';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';
import 'package:test_support/test_support.dart';

import 'gated_saves.dart';
import 'ordering_rules.dart';
import 'virtual_clock.dart';

enum OrderingEvent {
  edit,
  flush,
  import,
  saveSucceeds,
  saveFails,
  saveGivesUp,
  timer,
  elapse60,
}

const _maxOutstandingFlushes = 2;
const _maxSingleFailures = 2;
const _attemptsPerCycle = 3;
const _elapseStep = Duration(milliseconds: 60);
const _elapseThreshold = Duration(milliseconds: 200);
const _settleTurns = 1;
const _drainSteps = 40;

class _CountingDatabase extends LedgerDatabase {
  new(super.e, {required this.publishedIndex});

  final int Function() publishedIndex;

  int committedIndex = 0;

  @override
  Future<T> transaction<T>(
    Future<T> Function() action, {
    bool requireNew = false,
  }) async {
    final index = publishedIndex();
    final result = await super.transaction(action, requireNew: requireNew);
    committedIndex = index;
    return result;
  }
}

class OrderingWorld {
  new _() {
    final executor = NativeDatabase.memory().interceptWith(_saves);
    _db = _CountingDatabase(executor, publishedIndex: () => _publishedIndex);
    _store = DriftLedgerStore(_db, armTimer: _clock.arm);
    _bus = EventBus();
    _ledger = Ledger(bus: _bus);
    _processor = PersistenceProcessor(store: _store, bus: _bus);
  }

  static Future<OrderingWorld> create() async {
    final world = OrderingWorld._();
    await world._seed();
    return world;
  }

  final GatedSaves _saves = GatedSaves();

  final VirtualClock _clock = VirtualClock();

  late final _CountingDatabase _db;

  late final DriftLedgerStore _store;

  late final EventBus _bus;

  late final Ledger _ledger;

  late final PersistenceProcessor _processor;

  final List<LedgerState> _history = [];

  final Set<Violation> _violations = {};

  LedgerState? _disk;

  int? _diskChanges;

  int _outstandingFlushes = 0;

  int _edits = 0;

  int _singleFailures = 0;

  int _failuresInCycle = 0;

  bool _lastSaveGaveUp = false;

  bool _importStarted = false;

  ImportOutcome? _importOutcome;

  int? _importIndex;

  int? _rollbackIndex;

  int? _importFailedAt;

  String? _importFlushDefect;

  List<Violation> get violations => List.unmodifiable(_violations);

  ImportOutcome? get importOutcome => _importOutcome;

  LedgerView get ledger => _ledger.state;

  int get _publishedIndex => _history.length - 1;

  List<OrderingEvent> get enabled => [
    for (final event in OrderingEvent.values)
      if (_isEnabled(event)) event,
  ];

  Future<LedgerState> disk() async {
    final row = await _db
        .customSelect('SELECT total_changes() AS n')
        .getSingle();
    final changes = row.read<int>('n');
    final cached = _disk;
    if (cached != null && changes == _diskChanges) return cached;

    final loaded = await _store.load();
    _disk = loaded;
    _diskChanges = changes;
    return loaded;
  }

  Future<void> apply(OrderingEvent event) async {
    if (!_isEnabled(event)) {
      throw StateError('${event.name} is not enabled.');
    }
    switch (event) {
      case OrderingEvent.edit:
        _edit();
      case OrderingEvent.flush:
        unawaited(_flush());
      case OrderingEvent.import:
        unawaited(_import());
      case OrderingEvent.saveSucceeds:
        _succeed();
      case OrderingEvent.saveFails:
        _singleFailures++;
        _fail();
      case OrderingEvent.saveGivesUp:
        await _giveUp();
      case OrderingEvent.timer:
        _clock.fireNext();
      case OrderingEvent.elapse60:
        _clock.elapse(_elapseStep);
    }
    await _settle();
    await _check();
  }

  Future<void> finish() async {
    for (var step = 0; step < _drainSteps; step++) {
      if (_saves.isWaiting) {
        _succeed();
      } else if (_clock.armedCount > 0) {
        _clock.fireNext();
      } else {
        break;
      }
      await _settle();
      await _check();
    }
    final stored = await disk();
    _record(
      checkSettled(
        diskMatchesLedger: sameContents(stored, _ledger.state),
        pendingChanges: _store.pendingCount,
        unsettledFlushes: _outstandingFlushes,
        importUnsettled: _importStarted && _importOutcome == null,
      ),
    );
  }

  Future<void> close() async {
    await _processor.dispose();
    await _bus.dispose();
    await _db.close();
  }

  bool _isEnabled(OrderingEvent event) {
    final next = _clock.untilNextDue;
    return switch (event) {
      OrderingEvent.edit => true,
      OrderingEvent.flush => _outstandingFlushes < _maxOutstandingFlushes,
      OrderingEvent.import => !_importStarted,
      OrderingEvent.saveSucceeds => _saves.isWaiting,
      OrderingEvent.saveFails =>
        _saves.isWaiting && _singleFailures < _maxSingleFailures,
      OrderingEvent.saveGivesUp => _saves.isWaiting && _failuresInCycle == 0,
      OrderingEvent.timer => next != null,
      OrderingEvent.elapse60 => next != null && next > _elapseThreshold,
    };
  }

  Future<void> _seed() async {
    await _processor.start();
    final account = testAccount(id: testId(1), name: 'initial');
    _ledger.commands.addAccount(account);
    _ledger.commands.addCategory(
      testCategory(id: testId(2), name: 'initial category'),
    );
    _ledger.commands.addEntry(
      testEntry(id: testId(3), sourceID: account.id, categoryID: testId(2)),
    );
    var saved = false;
    unawaited(_processor.flush().whenComplete(() => saved = true));
    while (!saved) {
      if (_saves.isWaiting) _saves.succeed();
      await _settle();
    }
    _history.add(_ledger.state.snapshot());
    _db.committedIndex = 0;
    _bus.subscribe().listen(_onPublished);
  }

  void _onPublished(List<LedgerChange> changes) =>
      _history.add(_ledger.state.snapshot());

  Future<void> _settle() => pumpEventQueue(times: _settleTurns);

  void _edit() {
    final number = _edits++;
    final sourceID = _ledger.state.moneySources.keys.first;
    final categoryID = _ledger.state.categories.keys.first;
    final isAdd = number.isEven;
    final entry = testEntry(
      id: isAdd ? testId(100 + number) : _ledger.state.entries.keys.first,
      sourceID: sourceID,
      categoryID: categoryID,
      name: 'edit $number',
    );
    final commands = _ledger.commands;
    final save = isAdd ? commands.addEntry : commands.updateEntry;
    save(entry);
  }

  Future<void> _flush() async {
    _outstandingFlushes++;
    try {
      await _checkedFlush();
    } on PersistenceBarrierFailure {
      return;
    } finally {
      _outstandingFlushes--;
    }
  }

  Future<void> _checkedFlush() async {
    final callIndex = _publishedIndex;
    try {
      await _processor.flush();
    } on PersistenceBarrierFailure {
      _record(_flushThrew(callIndex));
      rethrow;
    }
    _record(
      checkFlushReturned(
        callIndex: callIndex,
        committedIndex: _db.committedIndex,
      ),
    );
  }

  Violation? _flushThrew(int callIndex) => checkFlushThrew(
    callIndex: callIndex,
    committedIndex: _db.committedIndex,
    publishedIndex: _publishedIndex,
    saveGaveUp: _lastSaveGaveUp,
  );

  Future<void> _import() async {
    _importStarted = true;
    final importer = MoneyManagerImporter(
      ledger: _ledger,
      flush: _importFlush,
      runner: (_) async => ImportBuilt(_importedState()),
    );
    final outcome = await importer.run(Uint8List(0));
    final failedAt = _importFailedAt;
    if (failedAt != null && _publishedIndex > failedAt) {
      _rollbackIndex = _publishedIndex;
    }
    _importOutcome = outcome;
  }

  Future<void> _importFlush() async {
    final callIndex = _importIndex = _publishedIndex;
    try {
      await _checkedFlush();
    } on PersistenceBarrierFailure {
      _importFlushDefect = _flushThrew(callIndex)?.knownDefect;
      _importFailedAt = _publishedIndex;
      rethrow;
    }
  }

  LedgerState _importedState() {
    final account = testAccount(id: testId(20), name: 'imported');
    final category = testCategory(id: testId(21), name: 'imported category');
    final entry = testEntry(
      id: testId(22),
      sourceID: account.id,
      categoryID: category.id,
      name: 'imported entry',
    );
    return LedgerState(
      moneySources: {account.id: AccountSource(account)},
      categories: {category.id: category},
      entries: {entry.id: entry},
    );
  }

  void _succeed() {
    _failuresInCycle = 0;
    _lastSaveGaveUp = false;
    _saves.succeed();
  }

  void _fail() {
    _failuresInCycle = (_failuresInCycle + 1) % _attemptsPerCycle;
    _lastSaveGaveUp = _failuresInCycle == 0;
    _saves.fail();
  }

  Future<void> _giveUp() async {
    for (var attempt = 0; attempt < _attemptsPerCycle; attempt++) {
      await _waitForSave();
      _fail();
      await _settle();
    }
  }

  Future<void> _waitForSave() async {
    for (var step = 0; step < _drainSteps && !_saves.isWaiting; step++) {
      _clock.fireNext();
      await _settle();
    }
  }

  Future<void> _check() async {
    _record(
      checkDisk(
        disk: await disk(),
        history: _history,
        committedIndex: _db.committedIndex,
      ),
    );
    final outcome = _importOutcome;
    if (outcome == null) return;
    _record(
      checkImport(
        outcome: outcome,
        importIndex: _importIndex ?? _publishedIndex,
        rollbackIndex: _rollbackIndex,
        committedIndex: _db.committedIndex,
        flushDefect: _importFlushDefect,
      ),
    );
  }

  void _record(Violation? violation) {
    if (violation != null) _violations.add(violation);
  }
}

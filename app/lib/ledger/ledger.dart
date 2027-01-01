import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/boot/ledger_reads.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/ledger/ledger_locked.dart';

typedef LedgerReplace = List<LedgerChange> Function(LedgerState replacement);

class Ledger extends ChangeNotifier implements LedgerReads {
  new({LedgerState? state, EventBus? bus})
    : _state = state ?? LedgerState(),
      bus = bus ?? EventBus();

  final LedgerState _state;

  final EventBus bus;

  @override
  late final LedgerView state = LedgerView.of(_state);

  late final LedgerCommands commands = createCommands(
    _mutate,
    _mutateWhenUnlocked,
  );

  @protected
  @visibleForTesting
  LedgerCommands createCommands(
    LedgerCommit commit,
    LedgerCommit commitWhenUnlocked,
  ) => LedgerCommands(commit, commitWhenUnlocked);

  int _revision = 0;

  @override
  int get revision => _revision;

  bool _locked = false;

  bool _disposed = false;

  List<LedgerChange> Function(LedgerState)? _deferred;

  bool get isLocked => _locked;

  Future<T> runExclusive<T>(
    Future<T> Function(LedgerReplace replace) body,
  ) async {
    if (_locked) throw const LedgerLocked();
    _locked = true;
    var open = true;
    List<LedgerChange> replace(LedgerState replacement) {
      if (!open) throw const LedgerLocked();
      return _apply((state) => state.replaceContents(replacement));
    }

    try {
      return await body(replace);
    } finally {
      open = false;
      _locked = false;
      scheduleMicrotask(_runDeferred);
    }
  }

  List<LedgerChange> _mutateWhenUnlocked(
    List<LedgerChange> Function(LedgerState) mutator,
  ) {
    if (!_locked) return _mutate(mutator);
    _deferred = mutator;
    return const [];
  }

  void _runDeferred() {
    final mutator = _deferred;
    _deferred = null;
    if (mutator == null || _disposed) return;
    _mutateWhenUnlocked(mutator);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<LedgerChange> _mutate(List<LedgerChange> Function(LedgerState) mutator) {
    if (_locked) throw const LedgerLocked();
    return _apply(mutator);
  }

  List<LedgerChange> _apply(List<LedgerChange> Function(LedgerState) mutator) {
    assert(
      ChangeNotifier.debugAssertNotDisposed(this),
      'The ledger was used after being disposed.',
    );

    final changes = mutator(_state);
    assert(() {
      _state.assertInvariants();
      return true;
    }(), 'Ledger invariants must hold after every mutation.');
    return _commit(changes);
  }

  List<LedgerChange> _commit(List<LedgerChange> changes) {
    if (changes.isEmpty) return changes;
    _revision += 1;
    bus.publish(changes);
    notifyListeners();
    return changes;
  }

  @override
  List<TransactionCategory> categories(CategoryKind kind) =>
      _state.categoriesGroupedByParent(kind);
}

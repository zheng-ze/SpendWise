import 'dart:math';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:test_support/test_support.dart';

import '../support/persistence_ordering/ordering_rules.dart';
import '../support/persistence_ordering/ordering_world.dart';

const _depth = 6;
const _seeds = 20;
const _randomLength = 30;
const _explorationTimeout = Timeout(Duration(minutes: 3));
const List<OrderingEvent> _firstEvents = [
  OrderingEvent.edit,
  OrderingEvent.flush,
  OrderingEvent.import,
];

String _describe(List<OrderingEvent> events) =>
    events.map((event) => event.name).join(', ');

class _Findings {
  String lastPath = '';

  final Set<OrderingRule> knownRules = {};

  final List<String> unexpected = [];

  void add(List<OrderingEvent> events, List<Violation> violations) {
    final path = _describe(events);
    for (final violation in violations) {
      if (violation.knownDefect != null) {
        knownRules.add(violation.rule);
      } else {
        unexpected.add('[$path] $violation');
      }
    }
  }
}

Future<OrderingWorld> _replay(List<OrderingEvent> events) async {
  final world = await OrderingWorld.create();
  for (final event in events) {
    await world.apply(event);
  }
  return world;
}

Future<void> _explore(List<OrderingEvent> events, _Findings findings) async {
  findings.lastPath = _describe(events);
  final world = await _replay(events);
  final next = world.enabled;
  await world.finish();
  findings.add(events, world.violations);
  await world.close();
  if (events.length == _depth) return;
  for (final event in next) {
    await _explore([...events, event], findings);
  }
}

Future<void> _runRandom(int seed, _Findings findings) async {
  final random = Random(seed);
  final world = await OrderingWorld.create();
  final events = <OrderingEvent>[];
  while (events.length < _randomLength) {
    final enabled = world.enabled;
    final event = enabled[random.nextInt(enabled.length)];
    events.add(event);
    printOnFailure('seed $seed: ${event.name}');
    await world.apply(event);
  }
  await world.finish();
  findings.add(events, world.violations);
  await world.close();
}

void main() {
  group('every sequence up to the depth limit', () {
    test('starts with an edit, a flush or an import', () async {
      final world = await OrderingWorld.create();
      addTearDown(world.close);

      expect(world.enabled, _firstEvents);
    });

    for (final first in _firstEvents) {
      final name = 'starting with ${first.name} breaks only known rules';
      test(name, timeout: _explorationTimeout, () async {
        final findings = _Findings();

        addTearDown(() => printOnFailure('last: ${findings.lastPath}'));

        await _explore([first], findings);

        expect(findings.unexpected, isEmpty);
        expect(findings.knownRules, {OrderingRule.r3, OrderingRule.r4});
      });
    }
  });

  const randomName = 'seeded long sequences break only known rules';
  test(randomName, timeout: _explorationTimeout, () async {
    for (var seed = 0; seed < _seeds; seed++) {
      final findings = _Findings();

      await _runRandom(seed, findings);

      expect(findings.unexpected, isEmpty, reason: 'seed $seed');
    }
  });

  group('known defects', () {
    test('an import is reported failed although a relaunch shows it '
        '($falseFailureTicket)', () async {
      final world = await _replay([
        OrderingEvent.import,
        OrderingEvent.edit,
        OrderingEvent.saveSucceeds,
        OrderingEvent.saveGivesUp,
      ]);
      addTearDown(world.close);

      expect(world.importOutcome, isA<ImportSaveFailed>());
      expect(world.violations, const [
        Violation(
          OrderingRule.r4,
          'flush called at batch 1 threw with batch 1 committed and 2 published',
          knownDefect: falseFailureTicket,
        ),
        Violation(
          OrderingRule.r3,
          'import at batch 1 reported failure but a relaunch shows it: '
          'batch 1 committed, rollback is batch 3',
          knownDefect: falseFailureTicket,
        ),
      ]);
    });

    test('a flush throws although its own changes are saved '
        '($falseFailureTicket)', () async {
      final world = await _replay([
        OrderingEvent.edit,
        OrderingEvent.flush,
        OrderingEvent.edit,
        OrderingEvent.saveSucceeds,
        OrderingEvent.saveGivesUp,
      ]);
      addTearDown(world.close);

      expect(world.violations, const [
        Violation(
          OrderingRule.r4,
          'flush called at batch 1 threw with batch 1 committed and 2 published',
          knownDefect: falseFailureTicket,
        ),
      ]);
    });
  });

  test('an edit made while an import is saving is gone after the import '
      'rolls back', () async {
    final world = await _replay([
      OrderingEvent.import,
      OrderingEvent.edit,
      OrderingEvent.saveGivesUp,
    ]);
    addTearDown(world.close);

    await world.finish();

    final stored = await world.disk();
    final names = [for (final entry in stored.entries.values) entry.name];
    expect(world.importOutcome, isA<ImportSaveFailed>());
    expect(names, ['entry']);
    expect(sameContents(stored, world.ledger), isTrue);
    expect(world.violations, isEmpty);
  });

  group('rules report a hand-made bad history', () {
    final account = testAccount(id: testId(1));
    final empty = LedgerState();
    final filled = LedgerState(
      moneySources: {account.id: AccountSource(account)},
    );

    test('a flush that returns before its batch is committed', () {
      final violation = checkFlushReturned(callIndex: 2, committedIndex: 1);

      expect(violation?.rule, OrderingRule.r1);
    });

    test('disk contents that differ from the committed batch', () {
      final violation = checkDisk(
        disk: empty,
        history: [empty, filled],
        committedIndex: 1,
      );

      expect(violation?.rule, OrderingRule.r2);
    });

    test('an import reported saved before it is committed', () {
      final violation = checkImport(
        outcome: const ImportSucceeded(),
        importIndex: 1,
        rollbackIndex: null,
        committedIndex: 0,
        flushDefect: null,
      );

      expect(violation?.rule, OrderingRule.r3);
      expect(violation?.knownDefect, isNull);
    });

    test('a failed import that a relaunch shows without a false flush '
        'failure', () {
      final violation = checkImport(
        outcome: const ImportSaveFailed(),
        importIndex: 1,
        rollbackIndex: 2,
        committedIndex: 1,
        flushDefect: null,
      );

      expect(violation?.rule, OrderingRule.r3);
      expect(violation?.knownDefect, isNull);
    });

    test('a flush that throws with everything committed', () {
      final violation = checkFlushThrew(
        callIndex: 1,
        committedIndex: 1,
        publishedIndex: 1,
        saveGaveUp: true,
      );

      expect(violation?.rule, OrderingRule.r4);
      expect(violation?.knownDefect, isNull);
    });

    test('a flush that throws with a later batch unsaved although no save '
        'gave up', () {
      final violation = checkFlushThrew(
        callIndex: 1,
        committedIndex: 1,
        publishedIndex: 2,
        saveGaveUp: false,
      );

      expect(violation?.rule, OrderingRule.r4);
      expect(violation?.knownDefect, isNull);
    });

    test('changes still pending after every save succeeded', () {
      final violation = checkSettled(
        diskMatchesLedger: true,
        pendingChanges: 1,
        unsettledFlushes: 0,
        importUnsettled: false,
      );

      expect(violation?.rule, OrderingRule.r5);
    });
  });
}

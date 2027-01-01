import 'dart:math';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/ledger/ledger_locked.dart';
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

  final List<String> violations = [];

  void add(List<OrderingEvent> events, List<Violation> found) {
    final path = _describe(events);
    for (final violation in found) {
      violations.add('[$path] $violation');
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
      final name = 'starting with ${first.name} breaks no rule';
      test(name, timeout: _explorationTimeout, () async {
        final findings = _Findings();

        addTearDown(() => printOnFailure('last: ${findings.lastPath}'));

        await _explore([first], findings);

        expect(findings.violations, isEmpty);
      });
    }
  });

  const randomName = 'seeded long sequences break no rule';
  test(randomName, timeout: _explorationTimeout, () async {
    for (var seed = 0; seed < _seeds; seed++) {
      final findings = _Findings();

      await _runRandom(seed, findings);

      expect(findings.violations, isEmpty, reason: 'seed $seed');
    }
  });

  group('a later batch that cannot be saved', () {
    test('leaves a saved import reported as succeeded', () async {
      final world = await _replay([
        OrderingEvent.import,
        OrderingEvent.saveSucceeds,
        OrderingEvent.edit,
        OrderingEvent.timer,
        OrderingEvent.saveGivesUp,
      ]);
      addTearDown(world.close);

      expect(world.importOutcome, isA<ImportSucceeded>());
      await world.finish();
      expect(sameContents(await world.disk(), world.ledger), isTrue);
      expect(world.violations, isEmpty);
    });

    test('does not fail a flush whose own changes are saved', () async {
      final world = await _replay([
        OrderingEvent.edit,
        OrderingEvent.flush,
        OrderingEvent.edit,
        OrderingEvent.saveSucceeds,
        OrderingEvent.timer,
        OrderingEvent.saveGivesUp,
      ]);
      addTearDown(world.close);

      expect(world.violations, isEmpty);
    });
  });

  test('an edit is refused while an import is saving', () async {
    final world = await _replay([OrderingEvent.import]);
    addTearDown(world.close);

    expect(world.enabled, isNot(contains(OrderingEvent.edit)));
    expect(world.attemptEdit, throwsA(isA<LedgerLocked>()));

    await world.apply(OrderingEvent.saveGivesUp);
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
      );

      expect(violation?.rule, OrderingRule.r3);
    });

    test('a failed import that a relaunch shows', () {
      final violation = checkImport(
        outcome: const ImportSaveFailed(),
        importIndex: 1,
        rollbackIndex: 2,
        committedIndex: 1,
      );

      expect(violation?.rule, OrderingRule.r3);
    });

    test('a flush that throws with everything committed', () {
      final violation = checkFlushThrew(callIndex: 1, committedIndex: 1);

      expect(violation?.rule, OrderingRule.r4);
    });

    test('a flush that still waits after its batch is committed', () {
      final violation = checkFlushWaiting(callIndex: 1, committedIndex: 1);

      expect(violation?.rule, OrderingRule.r4);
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

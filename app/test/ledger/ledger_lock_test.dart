import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_locked.dart';
import 'package:test_support/test_support.dart';

final _due = DateTime.utc(2026, 2, 15);

Ledger _ledgerWithDuePlan() {
  final ledger = Ledger();
  final account = testAccount();
  final category = testCategory(name: 'Bills');
  ledger.commands.addAccount(account);
  ledger.commands.addCategory(category);
  final anchor = DateTime.utc(2026, 1, 10);
  final plan = RecurringPlan(
    template: EntryTemplate(
      amount: Decimal.fromInt(-100),
      name: 'rent',
      sourceID: account.id,
      categoryID: category.id,
    ),
    frequency: RecurrenceFrequency.monthly,
    anchor: anchor,
    lastResolvedDate: anchor,
  );
  ledger.commands.addPlan(plan);
  return ledger;
}

Future<void> _whileLocked(Ledger ledger, void Function() action) {
  return ledger.runExclusive((_) async => action());
}

void main() {
  test('a write while locked throws and changes nothing', () async {
    final ledger = Ledger();
    final gate = Completer<void>();
    final held = ledger.runExclusive((_) => gate.future);

    expect(
      () => ledger.commands.addAccount(testAccount()),
      throwsA(isA<LedgerLocked>()),
    );
    expect(ledger.state.moneySources, isEmpty);
    expect(ledger.revision, 0);
    expect(const LedgerLocked().toString(), contains('locked'));
    gate.complete();
    await held;
  });

  test('a second exclusive run is refused while one is held', () async {
    final ledger = Ledger();
    final gate = Completer<void>();
    final held = ledger.runExclusive((_) => gate.future);

    await expectLater(
      ledger.runExclusive((_) async {}),
      throwsA(isA<LedgerLocked>()),
    );

    expect(ledger.isLocked, isTrue);
    gate.complete();
    await held;
    expect(ledger.isLocked, isFalse);
  });

  test('the lock is released when the body throws', () async {
    final ledger = Ledger();

    await expectLater(
      ledger.runExclusive((_) async => throw StateError('boom')),
      throwsStateError,
    );

    expect(ledger.isLocked, isFalse);
    ledger.commands.addAccount(testAccount());
    expect(ledger.state.moneySources, hasLength(1));
  });

  test('the replace callback is refused after release', () async {
    final ledger = Ledger();

    final replace = await ledger.runExclusive((replace) async => replace);

    expect(() => replace(LedgerState()), throwsA(isA<LedgerLocked>()));
  });

  test('due plans asked for while locked post once on release', () async {
    final ledger = _ledgerWithDuePlan();
    var batches = 0;
    ledger.bus.subscribe().listen((_) => batches++);

    await _whileLocked(ledger, () {
      expect(ledger.commands.resolvePlans(_due), isEmpty);
      expect(ledger.commands.resolvePlans(_due), isEmpty);
      expect(ledger.state.entries, isEmpty);
    });
    await pumpEventQueue();

    expect(ledger.state.entries, isNotEmpty);
    expect(batches, 1);
  });

  test('releasing without a deferred request posts nothing', () async {
    final ledger = _ledgerWithDuePlan();

    await _whileLocked(ledger, () {});
    await pumpEventQueue();

    expect(ledger.state.entries, isEmpty);
  });

  test('a disposed ledger skips deferred plans', () async {
    final ledger = _ledgerWithDuePlan();

    await _whileLocked(ledger, () {
      ledger.commands.resolvePlans(_due);
      ledger.dispose();
    });
    await pumpEventQueue();

    expect(ledger.state.entries, isEmpty);
  });

  test('a failing deferred post keeps the result of the run', () async {
    final errors = <Object>[];
    String? result;
    final ledger = _ledgerWithDuePlan();
    await ledger.bus.dispose();

    await runZonedGuarded(() async {
      result = await ledger.runExclusive((_) async {
        ledger.commands.resolvePlans(_due);
        return 'done';
      });
      await pumpEventQueue();
    }, (error, _) => errors.add(error));

    expect(result, 'done');
    expect(ledger.isLocked, isFalse);
    expect(errors.single, isA<StateError>());
  });
}

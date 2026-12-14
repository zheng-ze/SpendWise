import 'package:analysis/queries/month_pace_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

Decimal _d(String value) => Decimal.parse(value);

LedgerState _fixtureState() {
  final state = LedgerState();
  addPaceHistory(state);
  return state;
}

void main() {
  group('MonthPaceQuery', () {
    test('the fixture through the ledger gives the AC1 figures', () {
      final pace = evaluate(
        const MonthPaceQuery(),
        _fixtureState(),
        today: paceToday,
      );

      expect(pace.completeMonthCount, 10);
      expect(pace.spentSoFar, _d('167.40'));
      expect(pace.usual!.usualMonth, _d('841.32'));
      expect(pace.usual!.usualByToday, _d('81.42'));
      expect(pace.usual!.gap, _d('85.98'));
    });

    test('a new expense today adds to spent so far', () {
      final state = _fixtureState();
      state.addEntry(
        testEntry(
          id: testId(900),
          amount: _d('-10.00'),
          name: 'extra',
          sourceID: paceAccountID,
          categoryID: paceCategoryIDs[paceDining],
          date: paceToday,
        ),
      );

      final pace = evaluate(const MonthPaceQuery(), state, today: paceToday);

      expect(pace.spentSoFar, _d('177.40'));
    });

    test('moving today to the next day recomputes usual by today', () {
      final state = _fixtureState();

      final before = evaluate(const MonthPaceQuery(), state, today: paceToday);
      final after = evaluate(
        const MonthPaceQuery(),
        state,
        today: DateTime.utc(2026, 10, 4),
      );

      expect(before.usual!.usualByToday, _d('81.42'));
      expect(after.usual!.usualByToday, _d('108.56'));
      expect(after.cumulativeSpend, hasLength(4));
    });

    test('rolling into November completes October', () {
      final state = _fixtureState();

      final october = evaluate(
        const MonthPaceQuery(),
        state,
        today: DateTime.utc(2026, 10, 31),
      );
      final november = evaluate(
        const MonthPaceQuery(),
        state,
        today: DateTime.utc(2026, 11, 1),
      );

      expect(october.completeMonthCount, 10);
      expect(november.month, DateTime.utc(2026, 11, 1));
      expect(november.completeMonthCount, 11);
      expect(november.spentSoFar, Decimal.zero);
    });
  });
}

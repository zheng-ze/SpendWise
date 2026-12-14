import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/first_record_month_query.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/week_completeness_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/evaluate.dart';

const _accountID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _firstEntryID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _secondEntryID = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';

LedgerState _setup() {
  return LedgerState()
    ..addAccount(
      Account(id: _accountID, name: 'Checking', type: AccountType.checking),
    )
    ..addCategory(
      TransactionCategory(
        id: _foodID,
        name: 'Food',
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
}

void _addExpense(
  LedgerState state,
  String id,
  String amount, {
  required DateTime date,
  bool includeInAnalysis = true,
}) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'lunch',
      sourceID: _accountID,
      categoryID: _foodID,
      date: date,
      includeInAnalysis: includeInAnalysis,
    ),
  );
}

PeriodCompleteness _classify(
  DateTime start,
  DateTime end, {
  required DateTime? firstRecord,
  required DateTime today,
}) {
  return classifyPeriod(
    window: DateRange(start, end),
    firstRecordMonth: firstRecord,
    today: today,
  );
}

PeriodCompletenessResult _month(
  LedgerState state,
  DateTime month, {
  DateTime? today,
}) {
  return evaluate(MonthCompletenessQuery(month: month), state, today: today);
}

PeriodCompletenessResult _week(
  LedgerState state,
  DateTime day, {
  DateTime? today,
}) {
  return evaluate(
    WeekCompletenessQuery(containingDay: day),
    state,
    today: today,
  );
}

void main() {
  group('PeriodCompletenessResult', () {
    test('compares its classification inputs', () {
      final window = DateRange(
        DateTime.utc(2027, 4, 1),
        DateTime.utc(2027, 5, 1),
      );
      PeriodCompletenessResult build() => PeriodCompletenessResult(
        window: window,
        firstRecordMonth: DateTime.utc(2027, 1, 1),
        today: DateTime.utc(2027, 5, 1),
        state: PeriodCompleteness.complete,
      );

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
    });
  });

  group('classifyPeriod', () {
    final firstRecord = DateTime.utc(2027, 1, 1);
    final today = DateTime.utc(2027, 5, 15);

    test('covers the month cases', () {
      expect(
        _classify(
          DateTime.utc(2027, 4, 1),
          DateTime.utc(2027, 5, 1),
          firstRecord: firstRecord,
          today: today,
        ),
        PeriodCompleteness.complete,
      );
      expect(
        _classify(
          DateTime.utc(2027, 5, 1),
          DateTime.utc(2027, 6, 1),
          firstRecord: firstRecord,
          today: today,
        ),
        PeriodCompleteness.incomplete,
      );
      expect(
        _classify(
          DateTime.utc(2027, 7, 1),
          DateTime.utc(2027, 8, 1),
          firstRecord: firstRecord,
          today: today,
        ),
        PeriodCompleteness.incomplete,
      );
      expect(
        _classify(
          DateTime.utc(2026, 12, 1),
          DateTime.utc(2027, 1, 1),
          firstRecord: firstRecord,
          today: today,
        ),
        PeriodCompleteness.preRecord,
      );
      expect(
        _classify(
          DateTime.utc(2027, 4, 1),
          DateTime.utc(2027, 5, 1),
          firstRecord: null,
          today: today,
        ),
        PeriodCompleteness.preRecord,
      );
    });

    test('a month ending exactly today is complete', () {
      final firstOfJune = DateTime.utc(2027, 6, 1);

      expect(
        _classify(
          DateTime.utc(2027, 5, 1),
          firstOfJune,
          firstRecord: firstRecord,
          today: firstOfJune,
        ),
        PeriodCompleteness.complete,
      );
      expect(
        _classify(
          firstOfJune,
          DateTime.utc(2027, 7, 1),
          firstRecord: firstRecord,
          today: firstOfJune,
        ),
        PeriodCompleteness.incomplete,
      );
    });

    test('covers the week cases', () {
      expect(
        _classify(
          DateTime.utc(2027, 5, 3),
          DateTime.utc(2027, 5, 10),
          firstRecord: firstRecord,
          today: DateTime.utc(2027, 5, 10),
        ),
        PeriodCompleteness.complete,
      );
      expect(
        _classify(
          DateTime.utc(2027, 5, 10),
          DateTime.utc(2027, 5, 17),
          firstRecord: firstRecord,
          today: DateTime.utc(2027, 5, 12),
        ),
        PeriodCompleteness.incomplete,
      );
      expect(
        _classify(
          DateTime.utc(2026, 12, 28),
          DateTime.utc(2027, 1, 4),
          firstRecord: firstRecord,
          today: today,
        ),
        PeriodCompleteness.preRecord,
      );
    });
  });

  group('FirstRecordMonthQuery', () {
    test('an empty ledger has no first record month', () {
      expect(evaluate(const FirstRecordMonthQuery(), _setup()), isNull);
    });

    test('finds the earliest month across entry kinds', () {
      final state = _setup()
        ..setOpeningBalance(
          Decimal.parse('100'),
          _accountID,
          date: DateTime.utc(2027, 2, 10),
        );
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 1, 20),
        includeInAnalysis: false,
      );
      _addExpense(
        state,
        _secondEntryID,
        '-7.00',
        date: DateTime.utc(2027, 3, 5),
      );

      expect(
        evaluate(const FirstRecordMonthQuery(), state),
        DateTime.utc(2027, 1, 1),
      );
    });

    test('deleting the earliest entry moves the boundary', () {
      final state = _setup();
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 1, 4),
      );
      _addExpense(
        state,
        _secondEntryID,
        '-7.00',
        date: DateTime.utc(2027, 4, 1),
      );
      expect(
        evaluate(const FirstRecordMonthQuery(), state),
        DateTime.utc(2027, 1, 1),
      );

      state.deleteEntry(_firstEntryID);

      expect(
        evaluate(const FirstRecordMonthQuery(), state),
        DateTime.utc(2027, 4, 1),
      );
      expect(
        _month(state, DateTime.utc(2027, 1, 15)).state,
        PeriodCompleteness.preRecord,
      );
    });
  });

  group('MonthCompletenessQuery', () {
    test('an empty ledger classifies every month as pre-record', () {
      final result = _month(_setup(), DateTime.utc(2027, 4, 1));

      expect(result.state, PeriodCompleteness.preRecord);
      expect(result.firstRecordMonth, isNull);
    });

    test('normalizes the month and classifies it', () {
      final state = _setup();
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 1, 20),
      );

      final april = _month(state, DateTime(2027, 4, 15, 10, 30));

      expect(
        april.window,
        DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1)),
      );
      expect(april.state, PeriodCompleteness.complete);
      expect(april.firstRecordMonth, DateTime.utc(2027, 1, 1));
      expect(april.today, DateTime.utc(2027, 5, 15));
      expect(
        _month(state, DateTime.utc(2027, 5, 2)).state,
        PeriodCompleteness.incomplete,
      );
      expect(
        _month(state, DateTime.utc(2026, 12, 25)).state,
        PeriodCompleteness.preRecord,
      );
    });

    test('a day later turns the previous month complete', () {
      final state = _setup();
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 4, 5),
      );
      final april = DateTime.utc(2027, 4, 1);

      expect(
        _month(state, april, today: DateTime.utc(2027, 4, 30)).state,
        PeriodCompleteness.incomplete,
      );
      expect(
        _month(state, april, today: DateTime.utc(2027, 5, 1)).state,
        PeriodCompleteness.complete,
      );
    });

    test('equivalent month inputs build equal queries', () {
      expect(
        MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)),
        MonthCompletenessQuery(month: DateTime(2027, 4, 15, 10, 30)),
      );
      expect(
        MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)),
        isNot(MonthCompletenessQuery(month: DateTime.utc(2027, 5, 1))),
      );
    });
  });

  group('WeekCompletenessQuery', () {
    test('an empty ledger classifies every week as pre-record', () {
      expect(
        _week(_setup(), DateTime.utc(2027, 4, 7)).state,
        PeriodCompleteness.preRecord,
      );
    });

    test('normalizes to the Monday week and classifies it', () {
      final state = _setup();
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 1, 20),
      );

      final past = _week(state, DateTime(2027, 5, 5, 15, 30));
      final preRecord = _week(state, DateTime.utc(2027, 1, 1));

      expect(
        past.window,
        DateRange(DateTime.utc(2027, 5, 3), DateTime.utc(2027, 5, 10)),
      );
      expect(past.state, PeriodCompleteness.complete);
      expect(
        _week(state, DateTime.utc(2027, 5, 12)).state,
        PeriodCompleteness.incomplete,
      );
      expect(preRecord.state, PeriodCompleteness.preRecord);
      expect(
        preRecord.window,
        DateRange(DateTime.utc(2026, 12, 28), DateTime.utc(2027, 1, 4)),
      );
    });

    test('a week ending exactly today is complete', () {
      final state = _setup();
      _addExpense(
        state,
        _firstEntryID,
        '-13.50',
        date: DateTime.utc(2027, 1, 20),
      );

      final result = _week(
        state,
        DateTime.utc(2027, 5, 5),
        today: DateTime.utc(2027, 5, 10),
      );

      expect(result.state, PeriodCompleteness.complete);
    });

    test('equivalent days in one week build equal queries', () {
      expect(
        WeekCompletenessQuery(containingDay: DateTime.utc(2027, 5, 5)),
        WeekCompletenessQuery(containingDay: DateTime(2027, 5, 6, 23, 45)),
      );
    });
  });
}

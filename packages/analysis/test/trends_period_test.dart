import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/trends_period.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

const _accountID = '11111111-1111-1111-1111-111111111111';
const _otherID = '44444444-4444-4444-4444-444444444444';
const _currentOnlyID = '55555555-5555-5555-5555-555555555555';
final _today = DateTime.utc(2026, 10, 15);
final _endMonth = DateTime.utc(2026, 10, 1);

void _addCategory(
  LedgerState state,
  String id,
  String name, {
  String? parentID,
}) {
  state.addCategory(
    TransactionCategory(
      id: id,
      name: name,
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: parentID,
      symbol: 'tag',
    ),
  );
}

void _addEntry(
  LedgerState state,
  String id,
  String amount,
  DateTime date,
  String categoryID,
) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'entry',
      sourceID: _accountID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

LedgerState _stateWithAccount() {
  return LedgerState()..addAccount(
    Account(id: _accountID, name: 'Checking', type: AccountType.checking),
  );
}

LedgerState _populated() {
  final state = _stateWithAccount();
  _addCategory(state, foodID, 'Food');
  _addCategory(state, _otherID, 'Other');
  _addEntry(
    state,
    'e0000000-0000-0000-0000-000000000001',
    '-30',
    DateTime.utc(2026, 7, 2),
    foodID,
  );
  _addEntry(
    state,
    'e0000000-0000-0000-0000-000000000002',
    '-60',
    DateTime.utc(2026, 9, 2),
    foodID,
  );
  _addEntry(
    state,
    'e0000000-0000-0000-0000-000000000003',
    '-900',
    DateTime.utc(2026, 10, 2),
    _otherID,
  );
  return state;
}

MonthTrendsPeriod _month(
  LedgerState state, {
  DateTime? endPeriod,
  BreakdownLevel level = BreakdownLevel.categories,
}) {
  return trendsPeriod(
    items: analysisItems(state),
    state: state,
    endMonth: endPeriod ?? _endMonth,
    kind: CategoryKind.expense,
    level: level,
    today: _today,
  );
}

YearTrendsPeriod _year(LedgerState state) {
  return yearTrendsPeriod(
    items: analysisItems(state),
    state: state,
    endYear: 2026,
    kind: CategoryKind.expense,
    level: BreakdownLevel.categories,
    today: _today,
  );
}

Decimal _sum(Iterable<Decimal> totals) =>
    totals.fold(Decimal.zero, (sum, total) => sum + total);

void main() {
  group('month mode', () {
    test('a December aggregate includes committed future entries', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      _addCategory(state, _otherID, 'Other');
      _addCategory(state, _currentOnlyID, 'Current only');
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000021',
        '-30',
        DateTime.utc(2026, 7, 2),
        foodID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000022',
        '-60',
        DateTime.utc(2026, 9, 2),
        foodID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000023',
        '-900',
        DateTime.utc(2026, 10, 20),
        _currentOnlyID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000024',
        '-120',
        DateTime.utc(2026, 12, 2),
        _otherID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000027',
        '-700',
        DateTime.utc(2027, 1, 2),
        _otherID,
      );

      final summary = _month(state, endPeriod: DateTime.utc(2026, 12, 31));

      final actualMonths = summary.spread.slots
          .map((slot) => slot.month)
          .toList();
      expect(actualMonths, [
        for (var index = 0; index < 12; index++) DateTime.utc(2026, index + 1),
      ]);
      expect(actualMonths, isNot(contains(DateTime.utc(2027, 1))));
      expect(summary.spread.slots.last.total, Decimal.fromInt(120));
      expect(summary.breakdown.total, Decimal.fromInt(1110));
      expect(
        _sum(summary.spread.slots.map((slot) => slot.total)),
        summary.breakdown.total,
      );
      expect(summary.averages.completePeriodCount, 3);
      final food = summary.averages.rows.singleWhere(
        (row) => row.bucketID == foodID,
      );
      expect(food.numerator, Decimal.fromInt(90));
      expect(food.mean, Decimal.fromInt(30));
      final other = summary.averages.rows.singleWhere(
        (row) => row.bucketID == _otherID,
      );
      expect(other.numerator, Decimal.zero);
      expect(other.mean, Decimal.zero);
      final currentOnly = summary.averages.rows.singleWhere(
        (row) => row.bucketID == _currentOnlyID,
      );
      expect(currentOnly.numerator, Decimal.zero);
      expect(currentOnly.mean, Decimal.zero);
      expect(summary.highestMonth?.month, DateTime.utc(2026, 9));
    });

    test('equal highest months keep the earliest month', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      final bookings = [
        ('-40', DateTime.utc(2026, 7, 2)),
        ('-40', DateTime.utc(2026, 8, 2)),
      ];
      for (var i = 0; i < bookings.length; i++) {
        _addEntry(
          state,
          'e0000000-0000-0000-0000-0000000003${i}0',
          bookings[i].$1,
          bookings[i].$2,
          foodID,
        );
      }

      expect(_month(state).highestMonth?.month, DateTime.utc(2026, 7));
    });

    test('future month periods anchor to their own month', () {
      final state = _populated();
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000026',
        '-80',
        DateTime.utc(2027, 1, 2),
        foodID,
      );

      final january = _month(state, endPeriod: DateTime.utc(2027, 1, 20));
      final futureYearEnd = _month(state, endPeriod: DateTime.utc(2027, 12));

      expect(january.spread.slots.first.month, DateTime.utc(2026, 2));
      expect(futureYearEnd.spread.endMonth, DateTime.utc(2027, 12));
      expect(futureYearEnd.breakdown.total, Decimal.fromInt(80));
      expect(futureYearEnd.averages.completePeriodCount, 0);
      expect(futureYearEnd.averages.rows.single.mean, isNull);
    });

    test('separates whole spread, complete observations and averages', () {
      final summary = _month(_populated());

      expect(summary.breakdown.total, Decimal.fromInt(990));
      expect(
        _sum(summary.spread.slots.map((slot) => slot.total)),
        Decimal.fromInt(990),
      );
      expect(summary.largestRow?.bucketID, _otherID);
      expect(summary.highestMonth?.month, DateTime.utc(2026, 9));
      expect(summary.averages.completePeriodCount, 3);
      final food = summary.averages.rows.singleWhere(
        (row) => row.bucketID == foodID,
      );
      expect(food.numerator, Decimal.fromInt(90));
      expect(food.mean, Decimal.fromInt(30));
      final other = summary.averages.rows.singleWhere(
        (row) => row.bucketID == _otherID,
      );
      expect(other.numerator, Decimal.zero);
      expect(other.mean, Decimal.zero);
    });

    test('an empty history has no observations or available averages', () {
      final summary = _month(LedgerState());

      expect(summary.breakdown.total, Decimal.zero);
      expect(summary.largestRow, isNull);
      expect(summary.highestMonth, isNull);
      expect(summary.averages.available, isFalse);
      expect(summary.averages.completePeriodCount, 0);
    });

    test('only current month spending leaves averages unavailable', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000009',
        '-10',
        _endMonth,
        foodID,
      );

      final summary = _month(state);

      expect(summary.averages.completePeriodCount, 0);
      expect(summary.averages.available, isFalse);
      expect(summary.averages.rows.single.mean, isNull);
      expect(summary.breakdown.total, Decimal.fromInt(10));
    });

    test('the subcategory ranking preserves the Direct row identity', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      _addCategory(state, _otherID, 'Child', parentID: foodID);
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000007',
        '-30',
        DateTime.utc(2026, 7, 2),
        foodID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000008',
        '-70',
        DateTime.utc(2026, 7, 3),
        _otherID,
      );

      final summary = _month(state, level: BreakdownLevel.subcategories);

      expect(
        summary.breakdown.rows.map((row) => (row.bucketID, row.isDirect)),
        [(_otherID, false), (foodID, true)],
      );
      expect(summary.largestRow?.sharePercent, Decimal.fromInt(70));
    });

    test('editing the earliest record moves the first record month', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'A');
      _addCategory(state, _otherID, 'B');
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000004',
        '-1000',
        DateTime.utc(2025, 10, 4),
        foodID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000005',
        '-40',
        DateTime.utc(2026, 7, 2),
        _otherID,
      );
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000006',
        '-25',
        DateTime.utc(2026, 10, 2),
        _otherID,
      );
      final oldEntry = state.entries.values.first;
      final december = DateTime.utc(2026, 12);

      final accepted = _month(state, endPeriod: december);
      state.updateEntry(
        Entry(
          id: oldEntry.id,
          amount: oldEntry.amount,
          name: oldEntry.name,
          sourceID: oldEntry.sourceID,
          categoryID: oldEntry.categoryID,
          destinationID: oldEntry.destinationID,
          includeInAnalysis: oldEntry.includeInAnalysis,
          lifecycle: oldEntry.lifecycle,
          systemKind: oldEntry.systemKind,
          note: oldEntry.note,
          date: DateTime.utc(2026, 9, 4),
        ),
      );
      final revised = _month(state, endPeriod: december);

      expect(accepted.spread.earliestSpreadEndMonth, DateTime.utc(2025, 10));
      expect(accepted.breakdown.total, Decimal.fromInt(65));
      expect(accepted.largestRow?.bucketID, _otherID);
      expect(accepted.highestMonth?.month, DateTime.utc(2026, 7));
      expect(accepted.averages.completePeriodCount, 9);
      expect(revised.firstRecordMonth, DateTime.utc(2026, 7));
      expect(revised.spread.earliestSpreadEndMonth, DateTime.utc(2026, 10));
      expect(revised.breakdown.total, Decimal.fromInt(1065));
      expect(revised.largestRow?.bucketID, foodID);
      expect(revised.highestMonth?.month, DateTime.utc(2026, 9));
      expect(revised.averages.completePeriodCount, 3);
    });
  });

  group('year mode', () {
    test('sums the displayed calendar-year slots', () {
      final state = _populated();
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000007',
        '-15',
        DateTime.utc(2025, 3, 3),
        foodID,
      );

      final summary = _year(state);

      expect(summary.spread.slots, hasLength(3));
      expect(summary.breakdown.total, Decimal.fromInt(1005));
      expect(
        _sum(summary.spread.slots.map((slot) => slot.total)),
        summary.breakdown.total,
      );
      expect(summary.largestRow?.bucketID, _otherID);
    });

    test(
      'averages count complete empty years and exclude the incomplete year',
      () {
        final state = _stateWithAccount();
        _addCategory(state, foodID, 'Food');
        _addCategory(state, _otherID, 'Other');
        _addEntry(
          state,
          'e0000000-0000-0000-0000-000000000011',
          '-30',
          DateTime.utc(2024, 1, 2),
          foodID,
        );
        _addEntry(
          state,
          'e0000000-0000-0000-0000-000000000012',
          '-900',
          DateTime.utc(2026, 2, 2),
          _otherID,
        );

        final summary = _year(state);
        final food = summary.averages.rows.singleWhere(
          (row) => row.bucketID == foodID,
        );

        expect(summary.averages.completePeriodCount, 2);
        expect(food.numerator, Decimal.fromInt(30));
        expect(food.mean, Decimal.fromInt(15));
        expect(summary.highestYear?.year, 2024);
      },
    );

    test('equal highest years keep the earliest year', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      final bookings = [
        ('-10', DateTime.utc(2023, 3, 2)),
        ('-50', DateTime.utc(2024, 3, 2)),
        ('-50', DateTime.utc(2025, 3, 2)),
      ];
      for (var i = 0; i < bookings.length; i++) {
        _addEntry(
          state,
          'e0000000-0000-0000-0000-0000000002${i}0',
          bookings[i].$1,
          bookings[i].$2,
          foodID,
        );
      }

      expect(_year(state).highestYear?.year, 2024);
    });

    test('the highest year is the largest complete year', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      final bookings = [
        ('-10', DateTime.utc(2023, 3, 2)),
        ('-50', DateTime.utc(2024, 3, 2)),
        ('-20', DateTime.utc(2025, 3, 2)),
      ];
      for (var i = 0; i < bookings.length; i++) {
        _addEntry(
          state,
          'e0000000-0000-0000-0000-0000000001${i}0',
          bookings[i].$1,
          bookings[i].$2,
          foodID,
        );
      }

      final summary = _year(state);

      expect(summary.highestYear?.year, 2024);
      expect(summary.highestYear?.total, Decimal.fromInt(50));
    });

    test('averages are unavailable when no year has a baseline', () {
      final state = _stateWithAccount();
      _addCategory(state, foodID, 'Food');
      _addEntry(
        state,
        'e0000000-0000-0000-0000-000000000013',
        '-30',
        DateTime.utc(2025, 7, 2),
        foodID,
      );

      final summary = _year(state);

      expect(summary.averages.completePeriodCount, 0);
      expect(summary.averages.available, isFalse);
      expect(summary.averages.rows.single.mean, isNull);
      expect(summary.highestYear, isNull);
    });
  });
}

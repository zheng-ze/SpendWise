import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/trends_page_query.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _accountID = '11111111-1111-1111-1111-111111111111';
final _today = DateTime.utc(2026, 10, 15);

LedgerState _emptyLedger() {
  return LedgerState()..addAccount(
    Account(id: _accountID, name: 'Checking', type: AccountType.checking),
  );
}

void _addExpense(LedgerState state, int index, String amount, DateTime date) {
  state.addEntry(
    Entry(
      id: 'e0000000-0000-0000-0000-${index.toString().padLeft(12, '0')}',
      amount: Decimal.parse('-$amount'),
      name: 'entry',
      sourceID: _accountID,
      categoryID: foodID,
      date: date,
    ),
  );
}

LedgerState _populated() {
  final state = _emptyLedger();
  state.addCategory(
    TransactionCategory(
      id: foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      parentID: null,
      includeInAnalysis: true,
      symbol: 'tag',
    ),
  );
  _addExpense(state, 1, '30', DateTime.utc(2024, 3, 2));
  _addExpense(state, 2, '60', DateTime.utc(2026, 7, 2));
  _addExpense(state, 3, '90', DateTime.utc(2026, 10, 2));
  return state;
}

TrendsPage _page(
  LedgerState state,
  TrendsIntent intent, {
  DateTime? today,
  BreakdownLevel level = BreakdownLevel.categories,
}) {
  final query = TrendsPageQuery(intent: intent, level: level);
  return evaluate(query, state, today: today ?? _today);
}

TrendsIntent _initial() => TrendsIntent.initial(_today);

TrendsIntent _year(TrendsPage page) {
  return _initial().withMode(AnalysisPeriodMode.year, page.context);
}

void main() {
  group('month intent', () {
    test('returns the aligned bounds, basis and twelve slots', () {
      final page = _page(_populated(), _initial());

      expect(page.today, _today);
      expect(page.currentMonth, monthSerial(_today));
      expect(page.basis.selected, monthSerial(_today));
      expect(page.slotCount, 12);
      expect(page.selectedIndex, 9);
      expect(page, isA<MonthTrendsPage>());
      expect(page.bounds.earliestMonthEnd, lessThan(page.currentMonth));
      expect(page.isEmptyLedger, isFalse);
    });

    test('carries the usual comparison for the selected month', () {
      final page = _page(_populated(), _initial()) as MonthTrendsPage;

      expect(page.usual.selectedMonth, DateTime.utc(2026, 10));
    });

    test('the selected breakdown covers the selected month and kind', () {
      final state = _populated();
      final intent = _initial().withSlot(6, _page(state, _initial()).context);
      final page = _page(state, intent);
      final slot =
          (page as MonthTrendsPage).period.spread.slots[page.selectedIndex];

      expect(page.selectedIndex, 6);
      expect(page.selectedBreakdown.window, slot.window);
      expect(page.selectedBreakdown.kind, CategoryKind.expense);
      expect(page.selectedBreakdown.total, slot.total);
    });

    test(
      'a pinned selection ignores the clock but a followed one tracks it',
      () {
        final state = _populated();
        final context = _page(state, _initial()).context;
        final pinned = _initial().withSlot(3, context);
        final later = DateTime.utc(2027, 2, 3);

        expect(
          _page(state, pinned, today: later).basis.selected,
          pinned.selected,
        );
        expect(
          _page(state, _initial(), today: later).basis.selected,
          monthSerial(later),
        );
      },
    );

    test('the level and kind pass through to every read', () {
      final state = _populated();
      final intent = _initial().withKind(
        CategoryKind.income,
        _page(state, _initial()).context,
      );
      final page = _page(state, intent, level: BreakdownLevel.subcategories);

      expect(page.selectedBreakdown.kind, CategoryKind.income);
      expect(page.selectedBreakdown.level, BreakdownLevel.subcategories);
      expect(page.period.breakdown.level, BreakdownLevel.subcategories);
    });
  });

  group('year intent', () {
    test('returns three year slots', () {
      final state = _populated();
      final page = _page(state, _year(_page(state, _initial())));

      expect(page, isA<YearTrendsPage>());
      expect(page.slotCount, 3);
      expect(page.selectedIndex, 2);
      expect(page.selectedBreakdown.window.start, DateTime.utc(2026));
      expect(page.selectedBreakdown.window.end, DateTime.utc(2027));
    });

    test('the earliest year page contains the first record', () {
      final state = _populated();
      final page = _page(state, _year(_page(state, _initial())));

      expect(page.bounds.earliestYearEnd - 2, lessThanOrEqualTo(2024));
      expect(page.firstRecordMonth, DateTime.utc(2024, 3));
    });
  });

  group('empty ledger', () {
    test('reports an empty ledger with a full current year of slots', () {
      final page = _page(_emptyLedger(), _initial());

      expect(page.isEmptyLedger, isTrue);
      expect(page.firstRecordMonth, isNull);
      expect(page.slotCount, 12);
      expect(page.selectedBreakdown.rows, isEmpty);
      expect(page.selectedBreakdown.total, Decimal.zero);
    });

    test('year mode still returns its slots', () {
      final state = _emptyLedger();
      final page = _page(state, _year(_page(state, _initial())));

      expect(page.isEmptyLedger, isTrue);
      expect(page.slotCount, 3);
    });
  });

  test('queries with the same intent and level are equal', () {
    final same = TrendsPageQuery(
      intent: _initial(),
      level: BreakdownLevel.categories,
    );

    expect(
      same,
      TrendsPageQuery(intent: _initial(), level: BreakdownLevel.categories),
    );
    expect(
      same,
      isNot(
        TrendsPageQuery(
          intent: _initial(),
          level: BreakdownLevel.subcategories,
        ),
      ),
    );
    expect(
      same,
      isNot(
        TrendsPageQuery(
          intent: _initial().withKind(
            CategoryKind.income,
            TrendsContext(currentMonth: monthSerial(_today)),
          ),
          level: BreakdownLevel.categories,
        ),
      ),
    );
  });
}

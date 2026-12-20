import 'package:analysis/analysis_failure.dart';
import 'package:analysis/budgets/budget_overview.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

const _foodID = 'a0000000-0000-0000-0000-00000000000f';
const _hawkerID = 'a0000000-0000-0000-0000-0000000000a1';
const _transportID = 'a0000000-0000-0000-0000-0000000000b2';
const _coffeeID = 'a0000000-0000-0000-0000-0000000000c3';
const _lookalikeID = 'a0000000-0000-0000-0000-0000000000d4';
const _month = YearMonth(2026, 10);
final _october3 = DateTime.utc(2026, 10, 3);

TransactionCategory category(String id, String name, {String? parentID}) =>
    testCategory(
      id: id,
      name: name,
      colorHex: '#00AA00',
      parentID: parentID,
      symbol: 'restaurant',
    );

Budget budget(String? categoryID, String limit, {String? id}) =>
    Budget(id: id, categoryID: categoryID, limit: dec(limit));

LedgerView ledgerWith(List<Budget> budgets) {
  final categories = [
    category(_foodID, 'Food'),
    category(_hawkerID, 'Hawker', parentID: _foodID),
    category(_transportID, 'Transport'),
    category(_coffeeID, 'Coffee', parentID: _transportID),
    category(_lookalikeID, ' food '),
  ];
  return LedgerState(
    categories: {for (final c in categories) c.id: c},
    budgets: {for (final b in budgets) b.id: b},
  );
}

AnalysisItem spend(String? bucketID, String amount, {int day = 2}) =>
    AnalysisItem(
      bucketID: bucketID,
      amount: dec(amount),
      date: DateTime.utc(2026, 10, day),
      kind: CategoryKind.expense,
    );

BudgetsOverview overview(
  List<Budget> budgets, {
  List<AnalysisItem> items = const [],
  DateTime? today,
  YearMonth month = _month,
}) => budgetsOverview(
  state: ledgerWith(budgets),
  items: items,
  month: month,
  today: today ?? _october3,
);

void main() {
  group('All spending cap', () {
    test('the unscoped budget limit wins over category budgets', () {
      final result = overview([
        budget(null, '500', id: 'b0000000-0000-0000-0000-000000000001'),
        budget(_foodID, '100'),
        budget(_transportID, '200'),
      ]);

      expect(result.allSpending.cap, dec('500'));
      expect(
        result.allSpending.capBudgetID,
        'b0000000-0000-0000-0000-000000000001',
      );
    });

    test('without an unscoped budget it sums the top level budgets', () {
      final result = overview([
        budget(_foodID, '100'),
        budget(_transportID, '60'),
      ]);

      expect(result.allSpending.cap, dec('160'));
      expect(result.allSpending.capBudgetID, isNull);
    });

    test('an orphan subcategory budget counts toward the cap', () {
      final result = overview([
        budget(_hawkerID, '40'),
        budget(_transportID, '60'),
      ]);

      expect(result.allSpending.cap, dec('100'));
    });

    test('a configured parent suppresses its child in either order', () {
      final parentFirst = overview([
        budget(_foodID, '100'),
        budget(_hawkerID, '40'),
        budget(_transportID, '60'),
      ]);
      final childFirst = overview([
        budget(_transportID, '60'),
        budget(_hawkerID, '40'),
        budget(_foodID, '100'),
      ]);

      expect(parentFirst.allSpending.cap, dec('160'));
      expect(childFirst.allSpending.cap, dec('160'));
      expect(parentFirst.categoryBudgets.length, 3);
    });

    test('siblings under an unbudgeted parent contribute independently', () {
      final result = overview([
        budget(_hawkerID, '40'),
        budget(_coffeeID, '25'),
      ]);

      expect(result.allSpending.cap, dec('65'));
    });

    test('past, current and future months all use the one limit', () {
      final single = budget(null, '500');

      final months = [
        for (final m in [
          const YearMonth(2025, 1),
          _month,
          const YearMonth(2027, 3),
        ])
          overview([single], month: m).allSpending.cap,
      ];

      expect(months, [dec('500'), dec('500'), dec('500')]);
    });

    test('no budgets leaves the cap and allowance absent', () {
      final result = overview([], items: [spend(null, '12')]);

      expect(result.hasBudgets, isFalse);
      expect(result.allSpending.cap, isNull);
      expect(result.allSpending.remaining, isNull);
      expect(result.allSpending.allowance, isNull);
      expect(result.allSpending.spent, dec('12'));
    });
  });

  group('Spent so far', () {
    test('counts every expense bucket, not the sum of overlapping rows', () {
      final items = [
        spend(_foodID, '10'),
        spend(_hawkerID, '20'),
        spend(null, '5'),
        spend(_transportID, '7'),
        spend('transfer-expense:3', '3'),
        AnalysisItem(
          bucketID: _foodID,
          amount: dec('999'),
          date: DateTime.utc(2026, 10, 2),
          kind: CategoryKind.income,
        ),
        AnalysisItem(
          bucketID: _foodID,
          amount: dec('400'),
          date: DateTime.utc(2026, 9, 30),
          kind: CategoryKind.expense,
        ),
      ];

      final result = overview([
        budget(_foodID, '100'),
        budget(_hawkerID, '40'),
      ], items: items);

      final rowTotal = result.categoryBudgets.fold(
        Decimal.zero,
        (sum, row) => sum + row.spend,
      );
      expect(result.allSpending.spent, dec('45'));
      expect(rowTotal, dec('50'));
    });

    test('an empty month spends zero', () {
      final result = overview([budget(_foodID, '100')]);

      expect(result.allSpending.spent, Decimal.zero);
      expect(result.allSpending.remaining, dec('100'));
    });

    test('remaining stays signed when over the cap', () {
      final result = overview(
        [budget(null, '100')],
        items: [spend(_foodID, '130')],
      );

      expect(result.allSpending.remaining, dec('-30'));
    });
  });

  group('Category ranking', () {
    List<String> order(BudgetsOverview result) => [
      for (final row in result.categoryBudgets) row.name,
    ];

    test('orders by used share, highest first', () {
      final result = overview(
        [
          budget(_foodID, '100'),
          budget(_transportID, '100'),
          budget(_hawkerID, '100'),
        ],
        items: [
          spend(_foodID, '10'),
          spend(_transportID, '50'),
          spend(_hawkerID, '30'),
        ],
      );

      expect(order(result), ['Transport', 'Food', 'Hawker']);
    });

    test('equal ratios rank by name even when absolute spend differs', () {
      final result = overview(
        [budget(_transportID, '200'), budget(_foodID, '100')],
        items: [spend(_transportID, '100'), spend(_foodID, '50')],
      );

      expect(order(result), ['Food', 'Transport']);
    });

    test(
      'near equal ratios with the same displayed percent keep exact order',
      () {
        final result = overview(
          [budget(_foodID, '3000'), budget(_transportID, '3000')],
          items: [spend(_foodID, '1000'), spend(_transportID, '1000.01')],
        );

        expect(order(result), ['Transport', 'Food']);
      },
    );

    test('an over limit row keeps its real ratio above the rest', () {
      final result = overview(
        [budget(_foodID, '100'), budget(_transportID, '100')],
        items: [spend(_foodID, '99'), spend(_transportID, '150')],
      );

      expect(order(result), ['Transport', 'Food']);
      expect(result.categoryBudgets.first.remaining, dec('-50'));
      expect(result.categoryBudgets.first.utilizationRatio, dec('1.5'));
    });

    test('exact ties fall back to the normalized name, then the budget id', () {
      final first = budget(
        _foodID,
        '100',
        id: 'B0000000-0000-0000-0000-00000000000B',
      );
      final second = budget(
        _lookalikeID,
        '100',
        id: 'a0000000-0000-0000-0000-00000000000a',
      );
      final last = budget(_transportID, '100');

      final forward = overview([first, second, last]);
      final reverse = overview([last, second, first]);

      expect(order(forward), [' food ', 'Food', 'Transport']);
      expect(order(reverse), order(forward));
    });

    test('a budget on a missing category fails the read', () {
      final orphan = budget('a0000000-0000-0000-0000-0000000000ee', '100');

      expect(() => overview([orphan]), throwsA(isA<InconsistentLedger>()));
    });

    test('rows carry the parent name for subcategories', () {
      final result = overview([budget(_hawkerID, '100')]);

      expect(result.categoryBudgets.single.parentName, 'Food');
    });
  });

  group('Daily pace', () {
    BudgetAllowance? allowance({
      required DateTime today,
      YearMonth month = _month,
      String cap = '1200',
      String spent = '167.40',
    }) {
      final result = overview(
        [budget(null, cap)],
        items: [
          AnalysisItem(
            bucketID: null,
            amount: dec(spent),
            date: DateTime.utc(month.year, month.month, 2),
            kind: CategoryKind.expense,
          ),
        ],
        today: today,
        month: month,
      );
      return result.allSpending.allowance;
    }

    Decimal perDay(BudgetAllowance? value) {
      expect(value, isA<DailyAllowance>());
      return (value! as DailyAllowance).perDay;
    }

    test('divides the remaining allowance over the days after today', () {
      final value = perDay(allowance(today: _october3));

      expect(value.round(scale: 2), dec('36.88'));
      expect(value, isNot(dec('36.88')));
    });

    test('the first day divides over the rest of the month', () {
      final value = perDay(
        allowance(today: DateTime.utc(2026, 10, 1), spent: '0'),
      );

      expect(value.round(scale: 2), dec('40.00'));
    });

    test('the final day has no forward allowance', () {
      expect(allowance(today: DateTime.utc(2026, 10, 31)), isNull);
    });

    test('a leap February counts its 29 days', () {
      final value = perDay(
        allowance(
          today: DateTime.utc(2028, 2, 10),
          month: const YearMonth(2028, 2),
          cap: '190',
          spent: '0',
        ),
      );

      expect(value.round(scale: 2), dec('10.00'));
    });

    test('spend past the cap is Over budget', () {
      final pastCap = allowance(today: _october3, spent: '1300');

      expect(pastCap, const OverBudget());
    });

    test(
      'spend exactly at the cap is within budget with nothing left a day',
      () {
        final atCap = allowance(today: _october3, spent: '1200');

        expect(atCap, DailyAllowance(dec('0')));
      },
    );

    test('a December date counts the days to year end', () {
      final value = perDay(
        allowance(
          today: DateTime.utc(2026, 12, 30),
          month: const YearMonth(2026, 12),
          cap: '1200',
          spent: '0',
        ),
      );

      expect(value, dec('1200'));
    });

    test('a past or future selected month omits the allowance', () {
      final past = allowance(today: _october3, month: const YearMonth(2026, 9));
      final future = allowance(
        today: _october3,
        month: const YearMonth(2026, 11),
      );

      expect(past, isNull);
      expect(future, isNull);
    });
  });

  group('Row allowance', () {
    final october31 = DateTime.utc(2026, 10, 31);

    BudgetAllowance? foodAllowance(
      String limit,
      String spent, {
      DateTime? today,
      YearMonth month = _month,
      int day = 2,
    }) {
      final result = overview(
        [budget(_foodID, limit)],
        items: [spend(_foodID, spent, day: day)],
        today: today,
        month: month,
      );
      return result.categoryBudgets.single.allowance;
    }

    test('a category row allowance uses its own whole-month spend', () {
      final result = overview(
        [budget(_foodID, '380'), budget(_transportID, '560')],
        items: [spend(_foodID, '100')],
      );
      final byName = {
        for (final row in result.categoryBudgets) row.name: row.allowance,
      };

      expect(byName['Food'], DailyAllowance(dec('10')));
      expect(byName['Transport'], DailyAllowance(dec('20')));
    });

    test('spend equal to the limit is within budget', () {
      expect(foodAllowance('100', '100'), DailyAllowance(dec('0')));
    });

    test('spend above the limit is Over budget', () {
      expect(foodAllowance('100', '130'), const OverBudget());
    });

    test('Over budget holds on the final day', () {
      expect(foodAllowance('100', '101', today: october31), const OverBudget());
    });

    test('spend equal to the limit on the final day has no allowance', () {
      expect(foodAllowance('100', '100', today: october31), isNull);
    });

    test('the final day under the limit has no allowance', () {
      expect(foodAllowance('100', '40', today: october31), isNull);
    });

    test('an entry dated later this month makes the row Over budget', () {
      final value = foodAllowance('100', '120', day: 20);

      expect(value, const OverBudget());
    });

    test('a past or future selected month has no row allowance', () {
      final past = foodAllowance('100', '10', month: const YearMonth(2026, 9));
      final future = foodAllowance(
        '100',
        '10',
        month: const YearMonth(2026, 11),
      );

      expect(past, isNull);
      expect(future, isNull);
    });

    test('allowances compare by value', () {
      expect(DailyAllowance(dec('5')), DailyAllowance(dec('5')));
      expect(
        DailyAllowance(dec('5')).hashCode,
        DailyAllowance(dec('5')).hashCode,
      );
      expect(DailyAllowance(dec('5')), isNot(DailyAllowance(dec('6'))));
      expect(const OverBudget(), const OverBudget());
      expect(const OverBudget().hashCode, const OverBudget().hashCode);
      expect(const OverBudget(), isNot(DailyAllowance(dec('5'))));
    });

    test('All spending carries the allowance from spent and cap', () {
      final capped = overview(
        [budget(null, '1200')],
        items: [spend(null, '167.40')],
      );
      final over = overview([budget(null, '100')], items: [spend(null, '101')]);
      final uncapped = overview([]);

      expect(capped.allSpending.allowance, isA<DailyAllowance>());
      expect(over.allSpending.allowance, const OverBudget());
      expect(uncapped.allSpending.allowance, isNull);
    });
  });

  test('budget overview results compare by money values and rows', () {
    final first = overview(
      [budget(_foodID, '100', id: 'd0000000-0000-0000-0000-000000000001')],
      items: [spend(_foodID, '25')],
    );
    final second = overview(
      [budget(_foodID, '100', id: 'd0000000-0000-0000-0000-000000000001')],
      items: [spend(_foodID, '25')],
    );

    expect(first.categoryBudgets.single, second.categoryBudgets.single);
    expect(
      first.categoryBudgets.single.hashCode,
      second.categoryBudgets.single.hashCode,
    );
    expect(first.allSpending, second.allSpending);
    expect(first.allSpending.hashCode, second.allSpending.hashCode);
    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.categoryBudgets.clear, throwsUnsupportedError);
  });
}

import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_detail_period_query.dart';
import 'package:analysis/queries/category_detail_spread_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'category_detail_test.dart'
    show mainID, childID, accountID, category, today;
import 'support/evaluate.dart';

LedgerState seed() {
  final state = LedgerState();
  state.addAccount(
    Account(id: accountID, name: 'Bank', type: AccountType.checking),
  );
  state.addCategory(category(mainID));
  state.addCategory(category(childID, parent: mainID));
  return state;
}

void addExpense(
  LedgerState state,
  int id, {
  String bucket = childID,
  DateTime? date,
}) {
  state.addEntry(
    Entry(
      id: testId(id),
      name: 'Merchant',
      amount: Decimal.fromInt(-id),
      sourceID: accountID,
      categoryID: bucket,
      date: date ?? today,
    ),
  );
}

CategoryDetailPeriodQuery periodQuery({
  String main = mainID,
  AnalysisCategoryScope scope = const AllCategoryScope(),
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
  CategoryKind kind = CategoryKind.expense,
  DateTime? date,
}) {
  return CategoryDetailPeriodQuery(
    mainID: main,
    kind: kind,
    scope: scope,
    period: date ?? today,
    mode: mode,
  );
}

CategoryDetailSpreadQuery spreadQuery({
  AnalysisCategoryScope scope = const AllCategoryScope(),
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
  DateTime? end,
  DateTime? selected,
}) {
  return CategoryDetailSpreadQuery(
    mainID: mainID,
    kind: CategoryKind.expense,
    scope: scope,
    endPeriod: end ?? today,
    mode: mode,
    selectedPeriod: selected,
  );
}

void main() {
  test('period and spread totals follow the ledger', () {
    final state = seed();
    addExpense(state, 10);

    final period = evaluate(periodQuery(), state, today: today);
    final spread = evaluate(spreadQuery(selected: today), state, today: today);
    expect(period.totals.scopeTotal, Decimal.fromInt(10));
    expect(spread.selection?.entryIDs, [testId(10)]);

    addExpense(state, 20);

    final after = evaluate(periodQuery(), state, today: today);
    final afterSpread = evaluate(
      spreadQuery(selected: today),
      state,
      today: today,
    );
    expect(after.totals.scopeTotal, Decimal.fromInt(30));
    expect(afterSpread.selection?.entryIDs, [testId(20), testId(10)]);
    expect(afterSpread.slots.last.total, Decimal.fromInt(30));
  });

  test('normalized requests are equal and semantic inputs stay separate', () {
    final first = periodQuery();

    expect(
      periodQuery(main: mainID.toUpperCase(), date: DateTime(2026, 10, 31, 23)),
      first,
    );
    expect(periodQuery(scope: SubCategoryScope(childID)), isNot(first));
    expect(periodQuery(scope: const DirectCategoryScope()), isNot(first));
    expect(periodQuery(kind: CategoryKind.income), isNot(first));
    expect(periodQuery(mode: AnalysisPeriodMode.year), isNot(first));
    expect(periodQuery(date: DateTime.utc(2026, 9)), isNot(first));
    final noSelection = spreadQuery();
    final selected = spreadQuery(selected: today);
    expect(selected, isNot(noSelection));
    expect(spreadQuery(selected: DateTime(2026, 10, 31, 23)), selected);
    expect(spreadQuery(selected: DateTime.utc(2026, 9)), isNot(selected));
    expect(spreadQuery(end: DateTime.utc(2026, 9)), isNot(noSelection));
    expect(spreadQuery(mode: AnalysisPeriodMode.year), isNot(noSelection));
    expect(spreadQuery(scope: const DirectCategoryScope()), isNot(noSelection));
  });

  test('a sub category outside the main falls back to the whole main', () {
    final state = seed();
    addExpense(state, 10);

    final whole = evaluate(periodQuery(), state, today: today);
    final stale = evaluate(
      periodQuery(scope: SubCategoryScope(accountID)),
      state,
      today: today,
    );
    final income = evaluate(
      periodQuery(kind: CategoryKind.income),
      state,
      today: today,
    );

    expect(stale.totals.scopeTotal, whole.totals.scopeTotal);
    expect(income.totals.scopeTotal, Decimal.zero);
  });

  test('a spread read carries the day it was evaluated for', () {
    final state = seed();
    final nextDay = DateTime.utc(2026, 10, 16);

    final before = evaluate(spreadQuery(), state, today: today);
    final after = evaluate(spreadQuery(), state, today: nextDay);

    expect(before.today, today);
    expect(after.today, nextDay);
  });

  test('a future year endpoint throws while a future month is accepted', () {
    final state = seed();

    expect(
      () => evaluate(
        spreadQuery(mode: AnalysisPeriodMode.year, end: DateTime.utc(2027)),
        state,
        today: today,
      ),
      throwsArgumentError,
    );
    expect(evaluate(periodQuery(), state, today: today), isNotNull);
  });

  test('future month endpoints are read while future year endpoints fail', () {
    final state = seed();
    addExpense(state, 10, date: DateTime.utc(2026, 12, 5));
    addExpense(state, 20, date: DateTime.utc(2026, 12, 20));
    addExpense(state, 30, date: DateTime.utc(2027, 12, 10));

    final currentYear = evaluate(
      spreadQuery(
        end: DateTime.utc(2026, 12, 31),
        selected: DateTime.utc(2026, 12, 1),
      ),
      state,
      today: today,
    );
    final futureYear = evaluate(
      spreadQuery(
        end: DateTime.utc(2027, 12, 31),
        selected: DateTime.utc(2027, 12, 1),
      ),
      state,
      today: today,
    );

    expect(currentYear.slots.first.period, DateTime.utc(2026, 1));
    expect(currentYear.slots.last.period, DateTime.utc(2026, 12));
    expect(currentYear.selection?.total, Decimal.fromInt(30));
    expect(currentYear.selection?.entryIDs, [testId(20), testId(10)]);
    expect(futureYear.slots.first.period, DateTime.utc(2027, 1));
    expect(futureYear.slots.last.period, DateTime.utc(2027, 12));
    expect(futureYear.selection?.total, Decimal.fromInt(30));
    expect(futureYear.selection?.entryIDs, [testId(30)]);
    expect(
      () => evaluate(
        spreadQuery(
          mode: AnalysisPeriodMode.year,
          end: DateTime.utc(2027, 12, 31),
        ),
        state,
        today: today,
      ),
      throwsArgumentError,
    );
  });

  test('the scope identity names the resolved main and scope', () {
    final state = seed();

    String identity(AnalysisCategoryScope scope) {
      return periodQuery(scope: scope).resolveScope(state).identity;
    }

    expect(identity(const AllCategoryScope()), '$mainID|all');
    expect(identity(const DirectCategoryScope()), '$mainID|direct');
    expect(identity(SubCategoryScope(childID)), '$mainID|sub:$childID');
  });
}

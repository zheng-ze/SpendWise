import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/queries/plans_cash_flow_query.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _categoryID = '00000000-0000-4000-8000-0000000000c1';
final _may15 = DateTime.utc(2027, 5, 15);
final _may16 = DateTime.utc(2027, 5, 16);

({AnalysisQueries queries, Ledger ledger}) _setup() {
  final setup = setupAnalysis(today: _may15);
  setup.ledger.commands.addCategory(
    TransactionCategory(
      id: _categoryID,
      name: 'Salary',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  setup.ledger.commands.addAccount(
    Account(id: testId(1), name: 'Cash', type: AccountType.cash),
  );
  setup.ledger.commands.addAccount(
    Account(id: testId(2), name: 'Bank', type: AccountType.cash),
  );
  _deposit(setup.ledger, 1, testId(1), '100.00');
  return (queries: setup.queries, ledger: setup.ledger);
}

void _deposit(Ledger ledger, int n, String sourceID, String amount) {
  ledger.commands.addEntry(
    Entry(
      id: testId(900 + n),
      amount: Decimal.parse(amount),
      name: 'deposit',
      sourceID: sourceID,
      categoryID: _categoryID,
      date: DateTime.utc(2027, 1, 1),
    ),
  );
}

void main() {
  test('valueEqualsDomainPlansCashFlowForTheSameLedger', () {
    final setup = _setup();

    final result = setup.queries.read(const PlansCashFlowQuery());

    final expected = plansCashFlow(ledger: setup.ledger.state, today: _may15);
    expect(result.value, expected);
  });

  test('sameRevisionAndDayReturnTheMemoizedValue', () {
    final setup = _setup();
    final first = setup.queries.read(const PlansCashFlowQuery());

    final second = setup.queries.read(const PlansCashFlowQuery());

    expect(identical(second, first), isTrue);
  });

  test('newLedgerRevisionRecomputes', () {
    final setup = _setup();
    final before = setup.queries.read(const PlansCashFlowQuery());

    _deposit(setup.ledger, 2, testId(2), '25.00');
    final after = setup.queries.read(const PlansCashFlowQuery());

    expect(identical(after, before), isFalse);
    expect(
      after.value!.days.first.balance - before.value!.days.first.balance,
      Decimal.parse('25.00'),
    );
  });

  test('newTodayRecomputes', () {
    final setup = _setup();
    final before = setup.queries.read(const PlansCashFlowQuery());

    setup.queries.setToday(_may16);
    final after = setup.queries.read(const PlansCashFlowQuery());

    expect(identical(after, before), isFalse);
    expect(after.value!.days.first.date, _may16);
  });
}

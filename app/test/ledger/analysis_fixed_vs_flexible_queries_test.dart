import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/fixed_vs_flexible_query.dart';
import 'package:spendwise/ledger/analysis/summaries/fixed_vs_flexible.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

final _today = DateTime.utc(2027, 5, 15);
final _nextDay = DateTime.utc(2027, 5, 16);
final _endMonth = DateTime.utc(2027, 5, 1);
final _planAnchor = DateTime.utc(2027, 4, 16);
final _futureMonth = DateTime.utc(2027, 9, 1);
final _checkingID = testId(100);
final _foodID = testId(102);
final _planID = testId(103);

int _entryCounter = 0;

void _addExpense(Ledger ledger, String amount, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse(amount),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: _foodID,
      date: date,
    ),
  );
}

void _populate(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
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
  _addExpense(ledger, '-40.00', DateTime.utc(2027, 4, 9));
  _addExpense(ledger, '-25.00', DateTime.utc(2027, 5, 3));
  _addMonthlyPlan(ledger);
}

void _addMonthlyPlan(Ledger ledger) {
  final template = EntryTemplate(
    amount: Decimal.parse('-20'),
    name: 'plan',
    categoryID: _foodID,
    sourceID: _checkingID,
    includeInAnalysis: true,
  );
  ledger.commands.addPlan(
    RecurringPlan(
      id: _planID,
      template: template,
      frequency: RecurrenceFrequency.monthly,
      anchor: _planAnchor,
      lastResolvedDate: _planAnchor.subtract(const Duration(days: 1)),
    ),
  );
  ledger.commands.resolvePlans(_nextDay);
}

FixedVsFlexible _expected(Ledger ledger, DateTime endMonth, DateTime today) {
  return fixedVsFlexible(
    items: Accounting.analysisItems(ledger.state),
    state: ledger.state,
    endMonth: endMonth,
    today: today,
  );
}

Future<({Ledger ledger, AnalysisQueries queries, ManualRunner runner})>
_settled() async {
  final setup = setupAnalysis(today: _today);
  _populate(setup.ledger);
  await settle(setup.runner, setup.ledger);
  return (ledger: setup.ledger, queries: setup.queries, runner: setup.runner);
}

void main() {
  test('twoDatesInTheSameMonthShareTheMemoisedResult', () async {
    final setup = await _settled();

    final first = setup.queries.read(FixedVsFlexibleQuery(endMonth: _endMonth));
    final second = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: DateTime.utc(2027, 5, 23)),
    );

    expect(first.state, AnalysisQueryState.ready);
    expect(identical(second, first), isTrue);
    expect(first.value?.endMonth, _endMonth);
  });

  test('aFutureEndpointIsAccepted', () async {
    final setup = await _settled();

    final result = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _futureMonth),
    );

    expect(result.state, AnalysisQueryState.ready);
    expect(result.value?.endMonth, _futureMonth);
    expect(result.value, _expected(setup.ledger, _futureMonth, _today));
  });

  test('theValueEqualsThePureCalculationOnTheSameItemsAndState', () async {
    final setup = await _settled();

    final result = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );

    expect(result.value, _expected(setup.ledger, _endMonth, _today));
    expect(result.value?.total, greaterThan(Decimal.zero));
    expect(result.value?.plannedRecurring, greaterThan(Decimal.zero));
  });

  test('aPendingRevisionHasNoValueUntilItemsCatchUp', () async {
    final setup = setupAnalysis(today: _today);
    _populate(setup.ledger);

    final pending = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );
    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, isNull);

    await settle(setup.runner, setup.ledger);
    final settled = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.value, isNotNull);
  });

  test('aFailedRefreshFailsTheReadAndRetryRecovers', () async {
    final setup = setupAnalysis(today: _today);
    final error = StateError('refresh failed');
    _populate(setup.ledger);
    setup.runner.pending.last.completeError(error);
    await pumpEventQueue();

    final failed = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, isNull);
    expect(failed.failure, same(error));

    final retrying = setup.queries.retry();
    await settle(setup.runner, setup.ledger);
    await retrying;
    final recovered = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );
    expect(recovered.state, AnalysisQueryState.ready);
    expect(recovered.value, isNotNull);
  });

  test('aDayChangeReEvaluatesTheRead', () async {
    final setup = await _settled();
    final before = setup.queries.read(
      FixedVsFlexibleQuery(endMonth: _endMonth),
    );

    setup.queries.setToday(_nextDay);
    final after = setup.queries.read(FixedVsFlexibleQuery(endMonth: _endMonth));

    expect(identical(after, before), isFalse);
    expect(after.state, AnalysisQueryState.ready);
    expect(after.value, _expected(setup.ledger, _endMonth, _nextDay));
  });
}

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis/queries/savings_rate_query.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _monthsInSpread = 12;

final _today = DateTime.utc(2027, 5, 15);
final _endMonth = DateTime.utc(2027, 5, 1);
final _futureMonth = DateTime.utc(2027, 7, 1);
final _checkingID = testId(100);
final _payID = testId(101);
final _foodID = testId(102);

int _entryCounter = 0;

void _addEntry(Ledger ledger, String categoryID, String amount, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse(amount),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

TransactionCategory _category(String id, CategoryKind kind) {
  return TransactionCategory(
    id: id,
    name: 'Category $id',
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'tag',
  );
}

void _populate(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(_category(_payID, CategoryKind.income));
  ledger.commands.addCategory(_category(_foodID, CategoryKind.expense));
  _addEntry(ledger, _payID, '100.00', DateTime.utc(2027, 4, 2));
  _addEntry(ledger, _foodID, '-40.00', DateTime.utc(2027, 4, 9));
  _addEntry(ledger, _payID, '100.00', DateTime.utc(2027, 7, 2));
}

SavingsRate _expected(Ledger ledger, DateTime endMonth) {
  return savingsRate(
    items: Accounting.analysisItems(ledger.state),
    endMonth: endMonth,
    firstRecordMonth: firstRecordMonth(ledger.state),
    today: _today,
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

    final first = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));
    final second = setup.queries.read(
      SavingsRateQuery(endMonth: DateTime.utc(2027, 5, 23)),
    );

    expect(first.state, AnalysisQueryState.ready);
    expect(identical(second, first), isTrue);
    expect(first.value?.endMonth, _endMonth);
  });

  test('aFutureEndpointIsAcceptedWithIncompleteCommittedIncome', () async {
    final setup = await _settled();

    final result = setup.queries.read(SavingsRateQuery(endMonth: _futureMonth));
    final months = result.value?.months ?? const <SavingsRateMonth>[];

    expect(result.state, AnalysisQueryState.ready);
    expect(months.length, _monthsInSpread);
    expect(months.last.month, _futureMonth);
    expect(months.last.income, Decimal.parse('100.00'));
    expect(months.last.completeness, PeriodCompleteness.incomplete);
    expect(result.value, _expected(setup.ledger, _futureMonth));
  });

  test('theValueEqualsThePureCalculationOnTheSameItems', () async {
    final setup = await _settled();

    final result = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));

    expect(result.value, _expected(setup.ledger, _endMonth));
    expect(result.value?.averagedMonthCount, greaterThan(0));
  });

  test('aPendingRevisionHasNoValueUntilItemsCatchUp', () async {
    final setup = setupAnalysis(today: _today);
    _populate(setup.ledger);

    final pending = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));
    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, isNull);

    await settle(setup.runner, setup.ledger);
    final settled = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.value, isNotNull);
  });

  test('aFailedRefreshFailsTheReadAndRetryRecovers', () async {
    final setup = setupAnalysis(today: _today);
    final error = StateError('refresh failed');
    _populate(setup.ledger);
    setup.runner.pending.last.completeError(error);
    await pumpEventQueue();

    final failed = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, isNull);
    expect(failed.failure, same(error));

    final retrying = setup.queries.retry();
    await settle(setup.runner, setup.ledger);
    await retrying;
    final recovered = setup.queries.read(SavingsRateQuery(endMonth: _endMonth));
    expect(recovered.state, AnalysisQueryState.ready);
    expect(recovered.value, isNotNull);
  });
}

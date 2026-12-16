import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/month_spread_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _flaggedID = '99999999-9999-9999-9999-999999999999';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';
const _hiddenID = '66666666-6666-6666-6666-666666666666';

final _endMonth = DateTime.utc(2027, 5, 1);

void _populate(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addAccount(
    Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
  );
  ledger.commands.addAccount(
    Account(
      id: _flaggedID,
      name: 'Flagged',
      type: AccountType.savings,
      incomingTransfersAsExpenses: true,
    ),
  );
  for (final category in [
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _payID,
      name: 'Pay',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _hiddenID,
      name: 'Hidden',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: false,
      parentID: null,
      symbol: 'tag',
    ),
  ]) {
    ledger.commands.addCategory(category);
  }
  void entry(
    String id,
    String amount,
    DateTime date, {
    String? categoryID,
    String sourceID = _checkingID,
    String? destinationID,
    bool includeInAnalysis = true,
  }) {
    ledger.commands.addEntry(
      Entry(
        id: id,
        amount: Decimal.parse(amount),
        name: 'entry',
        sourceID: sourceID,
        destinationID: destinationID,
        categoryID: categoryID,
        date: date,
        includeInAnalysis: includeInAnalysis,
      ),
    );
  }

  const p = 'e0000000-0000-0000-0000-';
  entry(
    '${p}000000000001',
    '-4.00',
    DateTime.utc(2026, 12, 15),
    categoryID: _foodID,
    includeInAnalysis: false,
  );
  entry(
    '${p}000000000002',
    '-10.00',
    DateTime.utc(2027, 1, 5),
    categoryID: _foodID,
  );
  entry(
    '${p}000000000003',
    '40.00',
    DateTime.utc(2027, 1, 31),
    categoryID: _payID,
  );
  entry(
    '${p}000000000004',
    '-5.00',
    DateTime.utc(2027, 2, 1),
    categoryID: _foodID,
  );
  entry(
    '${p}000000000005',
    '-7.00',
    DateTime.utc(2027, 4, 1),
    categoryID: _foodID,
  );
  entry(
    '${p}000000000006',
    '-999.00',
    DateTime.utc(2027, 4, 3),
    categoryID: _foodID,
    includeInAnalysis: false,
  );
  entry(
    '${p}000000000007',
    '-6.00',
    DateTime.utc(2027, 4, 5),
    categoryID: _hiddenID,
  );
  entry(
    '${p}000000000008',
    '22.00',
    DateTime.utc(2027, 4, 7),
    destinationID: _savingsID,
  );
  entry(
    '${p}000000000009',
    '40.00',
    DateTime.utc(2027, 4, 8),
    destinationID: _flaggedID,
  );
  entry(
    '${p}000000000010',
    '15.00',
    DateTime.utc(2027, 4, 9),
    sourceID: _flaggedID,
    destinationID: _checkingID,
  );
  entry(
    '${p}000000000011',
    '-3.00',
    DateTime.utc(2027, 5, 2),
    categoryID: _foodID,
  );
  entry(
    '${p}000000000012',
    '-9.00',
    DateTime.utc(2027, 5, 20),
    categoryID: _foodID,
  );
  entry(
    '${p}000000000013',
    '50.00',
    DateTime.utc(2027, 5, 10),
    categoryID: _payID,
  );
  ledger.commands.setOpeningBalance(
    Decimal.parse('100'),
    _checkingID,
    date: DateTime.utc(2027, 3, 1),
  );
}

MonthSlot _slot(MonthSpread spread, int year, int month) {
  return spread.slots.singleWhere(
    (slot) => slot.month == DateTime.utc(year, month, 1),
  );
}

void main() {
  test('spreadFollowsMixedMemoAndRevisionGate', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;

    final loading = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(loading.state, AnalysisQueryState.loading);
    expect(loading.value, isNull);

    _populate(ledger);
    await settle(runner, ledger);
    final settled = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.sourceRevision, ledger.revision);
    expect(
      identical(
        queries.read(
          MonthSpreadQuery(
            endMonth: DateTime.utc(2027, 5, 20, 14, 45),
            kind: CategoryKind.expense,
          ),
        ),
        settled,
      ),
      isTrue,
    );
    expect(
      identical(
        queries.read(
          MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.income),
        ),
        settled,
      ),
      isFalse,
    );

    ledger.commands.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _foodID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );
    final retained = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, settled.sourceRevision);

    await settle(runner, ledger);
    final updated = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(updated.state, AnalysisQueryState.ready);
    expect(updated.sourceRevision, ledger.revision);
    expect(_slot(updated.value!, 2027, 5).total, Decimal.parse('14.00'));
  });

  test('movingEarliestDuringPendingRefreshKeepsSpreadCoherent', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    _populate(ledger);
    await settle(runner, ledger);

    final revision = ledger.revision;
    final settled = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(settled.sourceRevision, revision);
    expect(settled.value?.earliestSpreadEndMonth, _endMonth);
    expect(_slot(settled.value!, 2027, 1).total, Decimal.parse('10.00'));
    expect(_slot(settled.value!, 2027, 1).itemCount, 1);

    ledger.commands.deleteEntry('e0000000-0000-0000-0000-000000000001');

    final retained = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, revision);

    final freshMonth = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2026, 12, 15)),
    );
    expect(freshMonth.state, AnalysisQueryState.ready);
    expect(freshMonth.sourceRevision, ledger.revision);
    expect(freshMonth.value?.state, PeriodCompleteness.preRecord);
    expect(retained.sourceRevision, isNot(freshMonth.sourceRevision));

    await settle(runner, ledger);
    final accepted = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(accepted.sourceRevision, ledger.revision);
    expect(accepted.value?.earliestSpreadEndMonth, _endMonth);
    expect(_slot(accepted.value!, 2026, 12).total, Decimal.zero);
    expect(_slot(accepted.value!, 2026, 12).itemCount, 0);
    expect(
      queries
          .read(MonthCompletenessQuery(month: DateTime.utc(2026, 12, 15)))
          .sourceRevision,
      ledger.revision,
    );
  });

  test('dayChangeRecomputesSpreadWithoutRunnerWork', () async {
    final setup = setupAnalysis();
    _populate(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final queries = setup.queries;
    final calls = setup.runner.calls;
    var notifications = 0;
    queries.addListener(() => notifications++);

    queries.setToday(DateTime.utc(2027, 6, 1));
    expect(setup.runner.calls, calls);
    expect(notifications, 1);

    final spread = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(spread.state, AnalysisQueryState.ready);
    expect(spread.value?.currentMonth, DateTime.utc(2027, 6, 1));
    expect(_slot(spread.value!, 2027, 5).total, Decimal.parse('12.00'));
    expect(_slot(spread.value!, 2027, 5).itemCount, 2);

    final june = queries.read(
      MonthSpreadQuery(
        endMonth: DateTime.utc(2027, 6, 1),
        kind: CategoryKind.income,
      ),
    );
    expect(june.state, AnalysisQueryState.ready);
    expect(_slot(june.value!, 2027, 6).total, Decimal.zero);
    expect(_slot(june.value!, 2027, 6).itemCount, 0);
  });

  test('spreadFailureIsIsolated', () async {
    final setup = setupAnalysis();
    _populate(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final queries = setup.queries;

    final failed = queries.read(
      MonthSpreadQuery(
        endMonth: DateTime.utc(2027, 6, 1),
        kind: CategoryKind.expense,
      ),
    );
    expect(failed.state, AnalysisQueryState.failed);

    final period = queries.read(
      PeriodQuery(window: DateRange(_endMonth, DateTime.utc(2027, 6, 1))),
    );
    expect(period.state, AnalysisQueryState.ready);
    expect(period.value?.spent, Decimal.parse('12.00'));

    await queries.retry();
    final spread = queries.read(
      MonthSpreadQuery(endMonth: _endMonth, kind: CategoryKind.expense),
    );
    expect(spread.state, AnalysisQueryState.ready);
  });
}

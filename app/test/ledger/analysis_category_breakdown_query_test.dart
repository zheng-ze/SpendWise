import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_breakdown_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _flaggedID = '99999999-9999-9999-9999-999999999999';
const _mainID = '33333333-3333-3333-3333-333333333333';
const _childID = '44444444-4444-4444-4444-444444444444';
const _childlessID = '55555555-5555-5555-5555-555555555555';
const _payID = '66666666-6666-6666-6666-666666666666';
const _hiddenID = '77777777-7777-7777-7777-777777777777';
const _excludedParentID = '88888888-8888-8888-8888-888888888888';
const _excludedChildID = '99999999-9999-9999-9999-999999999992';
const _soloMainID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _soloChildID = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';

const _mayExpenseTotal = '85.00';
const _twoEditMayTotal = '195.00';
const _firstEditID = 'c0000000-0000-0000-0000-000000000001';
const _secondEditID = 'c0000000-0000-0000-0000-000000000002';

final _may = DateTime.utc(2027, 5, 1);
final _june = DateTime.utc(2027, 6, 1);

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
      id: _mainID,
      name: 'Main',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _childID,
      name: 'Child',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: _mainID,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _childlessID,
      name: 'Childless',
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
    TransactionCategory(
      id: _excludedParentID,
      name: 'Excluded parent',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: false,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _excludedChildID,
      name: 'Excluded child',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: _excludedParentID,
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
    '-10.00',
    DateTime.utc(2027, 5, 1),
    categoryID: _childID,
  );
  entry(
    '${p}000000000002',
    '-20.00',
    DateTime.utc(2027, 5, 31),
    categoryID: _mainID,
  );
  entry(
    '${p}000000000003',
    '-15.00',
    DateTime.utc(2027, 5, 12),
    categoryID: _childlessID,
  );
  entry(
    '${p}000000000004',
    '50.00',
    DateTime.utc(2027, 5, 10),
    categoryID: _payID,
  );
  entry(
    '${p}000000000005',
    '-999.00',
    DateTime.utc(2027, 5, 5),
    categoryID: _childID,
    includeInAnalysis: false,
  );
  entry(
    '${p}000000000006',
    '-6.00',
    DateTime.utc(2027, 5, 6),
    categoryID: _hiddenID,
  );
  entry(
    '${p}000000000007',
    '-8.00',
    DateTime.utc(2027, 5, 7),
    categoryID: _excludedChildID,
  );
  entry(
    '${p}000000000008',
    '22.00',
    DateTime.utc(2027, 5, 8),
    destinationID: _savingsID,
  );
  entry(
    '${p}000000000009',
    '40.00',
    DateTime.utc(2027, 5, 9),
    destinationID: _flaggedID,
  );
  entry(
    '${p}000000000010',
    '-99.00',
    DateTime.utc(2027, 6, 1),
    categoryID: _childID,
  );
  entry(
    '${p}000000000011',
    '-3.00',
    DateTime.utc(2026, 1, 1),
    categoryID: _childlessID,
  );
  entry(
    '${p}000000000012',
    '-4.00',
    DateTime.utc(2026, 12, 31),
    categoryID: _childlessID,
  );
  entry(
    '${p}000000000013',
    '-5.00',
    DateTime.utc(2027, 1, 1),
    categoryID: _childlessID,
  );
  entry(
    '${p}000000000014',
    '-7.00',
    DateTime.utc(2028, 12, 15),
    categoryID: _childID,
  );
}

PeriodBreakdown _readyBreakdown(
  AnalysisQueries queries, {
  required DateTime period,
  required AnalysisPeriodMode mode,
  required CategoryKind kind,
  required BreakdownLevel level,
}) {
  final read = queries.read(
    CategoryBreakdownQuery(
      period: period,
      mode: mode,
      kind: kind,
      level: level,
    ),
  );
  expect(read.state, AnalysisQueryState.ready);
  return read.value!;
}

Future<int> _editTwiceAndAcceptFirst(
  Ledger ledger,
  ManualRunner runner,
  AnalysisCache cache,
  int settledRevision,
) async {
  final base = runner.pending.length;
  ledger.commands.addEntry(
    Entry(
      id: _firstEditID,
      amount: Decimal.parse('-10.00'),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: _childID,
      date: DateTime.utc(2027, 5, 12),
    ),
  );
  final itemsAfterFirst = Accounting.analysisItems(ledger.state);
  ledger.commands.addEntry(
    Entry(
      id: _secondEditID,
      amount: Decimal.parse('-100.00'),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: _childID,
      date: DateTime.utc(2027, 5, 13),
    ),
  );
  expect(runner.pending.length, base + 2);
  runner.pending[base].complete(itemsAfterFirst);
  await pumpEventQueue();
  expect(cache.itemsSourceRevision, settledRevision + 1);
  expect(ledger.revision, settledRevision + 2);
  return base;
}

void main() {
  setUp(silenceDebugPrint);

  test('breakdownFollowsMixedMemoAndRevisionGate', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;

    final loading = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(loading.state, AnalysisQueryState.loading);
    expect(loading.value, isNull);
    expect(loading.sourceRevision, isNull);

    _populate(ledger);
    await settle(runner, ledger);
    final settled = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.sourceRevision, ledger.revision);
    expect(settled.value?.total, Decimal.parse(_mayExpenseTotal));

    ledger.commands.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _childID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );
    final retained = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, settled.sourceRevision);

    await settle(runner, ledger);
    final updated = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(updated.state, AnalysisQueryState.ready);
    expect(updated.sourceRevision, ledger.revision);
    expect(updated.value?.total, Decimal.parse('87.00'));
  });

  test('hierarchyAndItemsShareOneRevisionGate', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    ledger.commands.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    );
    ledger.commands.addCategory(
      TransactionCategory(
        id: _soloMainID,
        name: 'Solo',
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
    ledger.commands.addEntry(
      Entry(
        id: 'b0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-10.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _soloMainID,
        date: DateTime.utc(2027, 5, 5),
      ),
    );
    await settle(runner, ledger);

    final settled = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.subcategories,
      ),
    );
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.value?.rows.single.isDirect, isFalse);

    ledger.commands.addCategory(
      TransactionCategory(
        id: _soloChildID,
        name: 'Solo child',
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: _soloMainID,
        symbol: 'tag',
      ),
    );
    final retained = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.subcategories,
      ),
    );
    expect(retained.state, AnalysisQueryState.loading);
    expect(retained.value, settled.value);
    expect(retained.sourceRevision, settled.sourceRevision);
    expect(retained.value?.rows.single.isDirect, isFalse);

    await settle(runner, ledger);
    final updated = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.subcategories,
      ),
    );
    expect(updated.state, AnalysisQueryState.ready);
    expect(updated.sourceRevision, ledger.revision);
    expect(updated.value?.rows.single.isDirect, isTrue);
    expect(updated.value?.total, Decimal.parse('10.00'));
  });

  test('staleCompletionKeepsTheNewerBreakdown', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    _populate(ledger);
    await settle(runner, ledger);
    final base = runner.pending.length;

    PeriodBreakdown read() => _readyBreakdown(
      queries,
      period: _may,
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
      level: BreakdownLevel.categories,
    );
    final settledTotal = read().total;

    ledger.commands.addEntry(
      Entry(
        id: 'b0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-1.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _childID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );
    final itemsAfterFirst = Accounting.analysisItems(ledger.state);
    ledger.commands.addEntry(
      Entry(
        id: 'b0000000-0000-0000-0000-000000000002',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _childID,
        date: DateTime.utc(2027, 5, 13),
      ),
    );
    final itemsAfterBoth = Accounting.analysisItems(ledger.state);

    runner.pending[base + 1].complete(itemsAfterBoth);
    await pumpEventQueue();
    final newest = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(newest.state, AnalysisQueryState.ready);
    expect(newest.sourceRevision, ledger.revision);
    expect(newest.value?.total, settledTotal + Decimal.parse('3.00'));

    runner.pending[base].complete(itemsAfterFirst);
    await pumpEventQueue();
    final afterStale = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(afterStale.state, AnalysisQueryState.ready);
    expect(afterStale.sourceRevision, ledger.revision);
    expect(afterStale.value, newest.value);
    expect(afterStale.value?.total, settledTotal + Decimal.parse('3.00'));
  });

  test(
    'acceptedOlderRefreshDuringNewerPendingRetainsPublishedBreakdown',
    () async {
      final setup = setupAnalysis();
      final ledger = setup.ledger;
      final queries = setup.queries;
      final runner = setup.runner;
      final cache = setup.cache;
      _populate(ledger);
      await settle(runner, ledger);
      final settledRevision = ledger.revision;

      AnalysisQueryResult<PeriodBreakdown> read() => queries.read(
        CategoryBreakdownQuery(
          period: _may,
          mode: AnalysisPeriodMode.month,
          kind: CategoryKind.expense,
          level: BreakdownLevel.categories,
        ),
      );
      final settled = read();
      expect(settled.state, AnalysisQueryState.ready);
      expect(settled.sourceRevision, settledRevision);
      expect(settled.value?.total, Decimal.parse(_mayExpenseTotal));

      final base = await _editTwiceAndAcceptFirst(
        ledger,
        runner,
        cache,
        settledRevision,
      );
      final intermediate = read();
      expect(intermediate.state, AnalysisQueryState.loading);
      expect(intermediate.value, settled.value);
      expect(intermediate.sourceRevision, settled.sourceRevision);
      expect(intermediate.value?.total, Decimal.parse(_mayExpenseTotal));

      runner.pending[base + 1].complete(Accounting.analysisItems(ledger.state));
      await pumpEventQueue();
      final updated = read();
      expect(updated.state, AnalysisQueryState.ready);
      expect(updated.sourceRevision, ledger.revision);
      expect(updated.value?.total, Decimal.parse(_twoEditMayTotal));
    },
  );

  test(
    'acceptedOlderRefreshDuringNewerPendingLeavesUnreadBreakdownLoading',
    () async {
      final setup = setupAnalysis();
      final ledger = setup.ledger;
      final queries = setup.queries;
      final runner = setup.runner;
      final cache = setup.cache;
      _populate(ledger);
      await settle(runner, ledger);
      final settledRevision = ledger.revision;

      AnalysisQueryResult<PeriodBreakdown> read() => queries.read(
        CategoryBreakdownQuery(
          period: _may,
          mode: AnalysisPeriodMode.month,
          kind: CategoryKind.expense,
          level: BreakdownLevel.categories,
        ),
      );

      final base = await _editTwiceAndAcceptFirst(
        ledger,
        runner,
        cache,
        settledRevision,
      );
      final intermediate = read();
      expect(intermediate.state, AnalysisQueryState.loading);
      expect(intermediate.value, isNull);
      expect(intermediate.sourceRevision, isNull);

      runner.pending[base + 1].complete(Accounting.analysisItems(ledger.state));
      await pumpEventQueue();
      final updated = read();
      expect(updated.state, AnalysisQueryState.ready);
      expect(updated.sourceRevision, ledger.revision);
      expect(updated.value?.total, Decimal.parse(_twoEditMayTotal));
    },
  );

  test('failedRefreshRetainsBreakdownAndRetryRecovers', () async {
    final setup = setupAnalysis();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    _populate(ledger);
    await settle(runner, ledger);

    final settled = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(settled.state, AnalysisQueryState.ready);

    ledger.commands.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-1.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _childID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );
    runner.pending.last.completeError(StateError('boom'));
    await pumpEventQueue();
    await pumpEventQueue();

    final failed = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, settled.value);
    expect(failed.sourceRevision, settled.sourceRevision);

    final fresh = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.subcategories,
      ),
    );
    expect(fresh.state, AnalysisQueryState.failed);
    expect(fresh.value, isNull);
    expect(fresh.sourceRevision, isNull);

    final retrying = queries.retry();
    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await retrying;
    await pumpEventQueue();

    final recovered = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(recovered.state, AnalysisQueryState.ready);
    expect(recovered.sourceRevision, ledger.revision);
    expect(recovered.value?.total, Decimal.parse('86.00'));
  });

  test('memoIdentitySeparatesByKindLevelModeAndPeriod', () async {
    final setup = setupAnalysis();
    _populate(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final queries = setup.queries;

    AnalysisQueryResult<PeriodBreakdown> read({
      DateTime? period,
      AnalysisPeriodMode? mode,
      CategoryKind? kind,
      BreakdownLevel? level,
    }) => queries.read(
      CategoryBreakdownQuery(
        period: period ?? _may,
        mode: mode ?? AnalysisPeriodMode.month,
        kind: kind ?? CategoryKind.expense,
        level: level ?? BreakdownLevel.categories,
      ),
    );

    final first = read();
    expect(first.state, AnalysisQueryState.ready);
    expect(identical(read(), first), isTrue);
    expect(
      identical(
        queries.read(
          CategoryBreakdownQuery(
            period: DateTime(2027, 5, 20, 14, 45),
            mode: AnalysisPeriodMode.month,
            kind: CategoryKind.expense,
            level: BreakdownLevel.categories,
          ),
        ),
        first,
      ),
      isTrue,
    );

    expect(identical(read(kind: CategoryKind.income), first), isFalse);
    expect(
      identical(read(level: BreakdownLevel.subcategories), first),
      isFalse,
    );
    expect(identical(read(mode: AnalysisPeriodMode.year), first), isFalse);
    expect(identical(read(period: _june), first), isFalse);
  });

  test('dayRolloverKeepsBreakdownTotalsWithoutRunnerWork', () async {
    final setup = setupAnalysis();
    _populate(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final queries = setup.queries;
    final calls = setup.runner.calls;

    final before = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(before.state, AnalysisQueryState.ready);

    queries.setToday(DateTime.utc(2027, 6, 1));
    expect(setup.runner.calls, calls);

    final after = queries.read(
      CategoryBreakdownQuery(
        period: _may,
        mode: AnalysisPeriodMode.month,
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    expect(after.state, AnalysisQueryState.ready);
    expect(after.value, before.value);
    expect(after.value?.total, Decimal.parse(_mayExpenseTotal));
  });
}

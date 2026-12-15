import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/trends_period_query.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/trends_period.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_projection.dart';

import 'analysis_test_support.dart';

const _accountID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _otherID = '44444444-4444-4444-4444-444444444444';
final _today = DateTime.utc(2026, 10, 15);
final _endMonth = DateTime.utc(2026, 10, 1);

void _addCategory(Ledger ledger, String id, String name, {String? parentID}) {
  ledger.commands.addCategory(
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
  Ledger ledger,
  String id,
  String amount,
  DateTime date,
  String categoryID,
) {
  ledger.commands.addEntry(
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

void _populate(Ledger ledger, {bool currentOnly = false}) {
  ledger.commands.addAccount(
    Account(id: _accountID, name: 'Checking', type: AccountType.checking),
  );
  _addCategory(ledger, _foodID, 'Food');
  if (currentOnly) {
    _addEntry(
      ledger,
      'e0000000-0000-0000-0000-000000000009',
      '-10',
      _endMonth,
      _foodID,
    );
    return;
  }
  _addCategory(ledger, _otherID, 'Other');
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000001',
    '-30',
    DateTime.utc(2026, 7, 2),
    _foodID,
  );
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000002',
    '-60',
    DateTime.utc(2026, 9, 2),
    _foodID,
  );
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000003',
    '-900',
    DateTime.utc(2026, 10, 2),
    _otherID,
  );
}

void _populateForEdit(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _accountID, name: 'Checking', type: AccountType.checking),
  );
  _addCategory(ledger, _foodID, 'A');
  _addCategory(ledger, _otherID, 'B');
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000004',
    '-1000',
    DateTime.utc(2025, 10, 4),
    _foodID,
  );
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000005',
    '-40',
    DateTime.utc(2026, 7, 2),
    _otherID,
  );
  _addEntry(
    ledger,
    'e0000000-0000-0000-0000-000000000006',
    '-25',
    DateTime.utc(2026, 10, 2),
    _otherID,
  );
}

AnalysisQueryResult<MonthTrendsPeriod> _read(
  AnalysisQueries queries, {
  BreakdownLevel level = BreakdownLevel.categories,
  DateTime? endPeriod,
}) {
  final result = queries.read(
    TrendsPeriodQuery(
      endPeriod: endPeriod ?? _endMonth,
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
      level: level,
    ),
  );
  return AnalysisQueryResult<MonthTrendsPeriod>(
    value: result.value as MonthTrendsPeriod?,
    state: result.state,
    sourceRevision: result.sourceRevision,
  );
}

AnalysisQueryResult<TrendsPeriod> _readAt(
  AnalysisQueries queries, {
  required DateTime endPeriod,
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
}) => queries.read(
  TrendsPeriodQuery(
    endPeriod: endPeriod,
    mode: mode,
    kind: CategoryKind.expense,
    level: BreakdownLevel.categories,
  ),
);

void main() {
  setUp(silenceDebugPrint);

  test(
    'future Trends month identities normalize and stay revision-gated',
    () async {
      final fixture = setupAnalysis(today: _today);
      _populate(fixture.ledger);
      _addEntry(
        fixture.ledger,
        'e0000000-0000-0000-0000-000000000026',
        '-80',
        DateTime.utc(2027, 1, 2),
        _foodID,
      );
      await settle(fixture.runner, fixture.ledger);
      final december = _readAt(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12, 1),
      );
      final equivalentDecember = _readAt(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12, 24),
      );

      expect(december.state, AnalysisQueryState.ready);
      expect(equivalentDecember, same(december));
      final rejectedYear = _readAt(
        fixture.queries,
        endPeriod: DateTime.utc(2027),
        mode: AnalysisPeriodMode.year,
      );
      expect(rejectedYear.state, AnalysisQueryState.failed);

      _addEntry(
        fixture.ledger,
        'e0000000-0000-0000-0000-000000000025',
        '-500',
        DateTime.utc(2026, 12, 5),
        _foodID,
      );
      final pending = _readAt(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12, 15),
      );
      expect(pending.state, AnalysisQueryState.loading);
      expect(pending.value, december.value);
      expect(pending.sourceRevision, december.sourceRevision);
      await settle(fixture.runner, fixture.ledger);
      final refreshed = _readAt(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12, 15),
      );
      expect(refreshed.state, AnalysisQueryState.ready);
      expect(refreshed.sourceRevision, fixture.ledger.revision);
      expect(
        (refreshed.value! as MonthTrendsPeriod).breakdown.total,
        Decimal.fromInt(1490),
      );
    },
  );

  test('mixed read retains its aggregate through failure and retry', () async {
    final fixture = setupAnalysis(today: _today);
    _populate(fixture.ledger, currentOnly: true);
    final loading = _read(fixture.queries);
    expect(loading.state, AnalysisQueryState.loading);
    await settle(fixture.runner, fixture.ledger);
    final acceptedResult = _read(fixture.queries);
    final accepted = acceptedResult.value!;
    expect(accepted.averages.completePeriodCount, 0);
    expect(accepted.averages.available, isFalse);
    expect(accepted.averages.rows.single.mean, isNull);

    _addEntry(
      fixture.ledger,
      'e0000000-0000-0000-0000-000000000010',
      '-5',
      _endMonth,
      _foodID,
    );
    final pending = _read(fixture.queries);
    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, accepted);
    fixture.runner.pending.last.completeError(StateError('compute failed'));
    await pumpEventQueue();
    final failed = _read(fixture.queries);
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, accepted);

    final retry = fixture.queries.retry();
    fixture.runner.pending.last.complete(analysisItems(fixture.ledger.state));
    await retry;
    expect(_read(fixture.queries).value!.breakdown.total, Decimal.fromInt(15));
  });

  test(
    'editing the earliest record keeps the projected aggregate on one revision',
    () async {
      final fixture = setupAnalysis(today: _today);
      _populateForEdit(fixture.ledger);
      final oldEntry = fixture.ledger.state.entries.values.first;
      await settle(fixture.runner, fixture.ledger);
      final acceptedResult = _read(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12),
      );
      final accepted = acceptedResult.value!;
      expect(acceptedResult.sourceRevision, fixture.ledger.revision);
      expect(accepted.spread.earliestSpreadEndMonth, DateTime.utc(2025, 10));
      expect(accepted.breakdown.total, Decimal.fromInt(65));
      expect(accepted.largestRow?.bucketID, _otherID);
      expect(accepted.highestMonth?.month, DateTime.utc(2026, 7));
      expect(accepted.averages.completePeriodCount, 9);

      fixture.ledger.commands.updateEntry(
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
      final pending = _read(fixture.queries, endPeriod: DateTime.utc(2026, 12));
      expect(pending.state, AnalysisQueryState.loading);
      expect(pending.value, accepted);
      expect(pending.sourceRevision, acceptedResult.sourceRevision);
      expect(
        _project(fixture.queries, fixture.ledger),
        const SectionLoading<TrendsBody>(),
      );

      await settle(fixture.runner, fixture.ledger);
      final revisedResult = _read(
        fixture.queries,
        endPeriod: DateTime.utc(2026, 12),
      );
      final revised = revisedResult.value!;
      final december = DateTime.utc(2026, 12);
      final october = DateTime.utc(2026, 10);
      final projectionIntent = TrendsIntent(
        kind: CategoryKind.expense,
        mode: AnalysisPeriodMode.month,
        spreadEnd: monthSerial(december),
        selected: monthSerial(october),
        rememberedMonth: 10,
        followsCurrent: false,
      );
      final ready =
          _project(
                fixture.queries,
                fixture.ledger,
                intent: projectionIntent,
              ).valueOrNull!
              as TrendsReadyBody;
      expect(revised.firstRecordMonth, DateTime.utc(2026, 7));
      expect(revised.spread.earliestSpreadEndMonth, DateTime.utc(2026, 10));
      expect(revised.breakdown.total, Decimal.fromInt(1065));
      expect(revised.largestRow?.bucketID, _foodID);
      expect(revised.highestMonth?.month, DateTime.utc(2026, 9));
      expect(revised.averages.completePeriodCount, 3);
      expect(revisedResult.sourceRevision, fixture.ledger.revision);
      expect(ready.periodSummary.breakdown.total, revised.breakdown.total);
      expect(ready.periodSummary.firstRecordMonth, revised.firstRecordMonth);
    },
  );
}

SectionState<TrendsBody> _project(
  AnalysisQueries queries,
  Ledger ledger, {
  TrendsIntent? intent,
}) => projectTrends(
  queries: queries,
  intent: intent ?? TrendsIntent.initial(_today),
  today: _today,
  ledgerRevision: ledger.revision,
  categories: const {},
  preferences: (
    chart: settings.BreakdownChart.donut,
    level: settings.BreakdownLevel.categories,
    colours: settings.ChartColours.categoryColours,
  ),
);

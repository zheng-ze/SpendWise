import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/breakdowns/category_breakdown.dart'
    as analysis;
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/queries/category_breakdown_query.dart';
import 'package:spendwise/ledger/analysis/summaries/trends_period.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/display_preferences.dart' as settings;
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_projection.dart';

import '../../ledger/analysis_test_support.dart';
import 'trends_test_support.dart';

final _today = DateTime.utc(2026, 10, 3);

void main() {
  setUp(silenceDebugPrint);

  test(
    'October categories preserve ranking, Decimal totals and bare signs',
    () async {
      final harness = await readyHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
      );
      final breakdown = harness.ready.breakdown;
      final periodSummary = harness.ready.periodSummary as MonthTrendsPeriod;
      expect(periodSummary.spread.slots, hasLength(12));
      expect(periodSummary.breakdown.total, greaterThan(Decimal.zero));
      expect(periodSummary.averages.completePeriodCount, greaterThan(0));
      expect(breakdown.period, DateTime.utc(2026, 10));
      expect(breakdown.total, Decimal.parse('167.40'));
      final nameValues = breakdown.rows.map((row) => row.name);
      expect(nameValues, ['Dining', 'Groceries', 'Transport']);
      final formattedAmountValues = breakdown.rows.map(
        (row) => row.formattedAmount,
      );
      expect(formattedAmountValues, ['-83.90', '-73.50', '-10.00']);
      final formattedShareValues = breakdown.rows.map(
        (row) => row.formattedShare,
      );
      expect(formattedShareValues, ['50.1%', '43.9%', '6.0%']);
      final amountTotal = breakdown.rows.fold(
        Decimal.zero,
        (sum, row) => sum + row.amount,
      );
      final shareTotal = breakdown.rows.fold(
        Decimal.zero,
        (sum, row) => sum + row.sharePercent,
      );
      expect(amountTotal, breakdown.total);
      expect(shareTotal, Decimal.fromInt(100));
      expect(breakdown.rows.clear, throwsUnsupportedError);
    },
  );

  test(
    'subcategory preference resolves child and Direct parent metadata',
    () async {
      final preferences = settings.DisplayPreferences(
        breakdownLevel: settings.BreakdownLevel.subcategories,
        breakdownChart: settings.BreakdownChart.categoryMap,
        chartColours: settings.ChartColours.contrasting,
      );
      final overrides = [
        initialDisplayPreferencesProvider.overrideWithValue(preferences),
      ];
      final harness = TrendsHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
        overrides: overrides,
      );
      await harness.settle();
      final breakdown = harness.ready.breakdown;
      expect(
        harness.ready.periodSummary.breakdown.level,
        analysis.BreakdownLevel.subcategories,
      );
      expect(breakdown.chart, settings.BreakdownChart.categoryMap);
      expect(breakdown.colours, settings.ChartColours.contrasting);
      final nameValues = breakdown.rows.map((row) => row.name);
      expect(nameValues, [
        'Dining',
        'Supermarket',
        'Fresh Market',
        'Direct to Groceries',
        'Transport',
      ]);
      final direct = breakdown.rows.singleWhere((row) => row.isDirect);
      expect(direct.parentContext, 'Groceries');
      expect(direct.savedHex, '#34C759');
      expect(direct.formattedAmount, '-12.40');
      expect(direct.navigationTarget?.mainID, direct.mainBucketID);
      final child = breakdown.rows.singleWhere(
        (row) => row.name == 'Supermarket',
      );
      expect(child.parentContext, 'Groceries');
      expect(child.savedHex, '#30D158');
      expect(child.formattedShare, '25.4%');
    },
  );
  test(
    'income retains its plus sign and successful absence is empty',
    () async {
      final harness = await readyHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
      );
      harness.viewModel.setKind(TrendsKind.income);
      await harness.settle();
      final periodSummary = harness.ready.periodSummary;
      final row = harness.ready.breakdown.rows.single;
      expect(row.name, 'Salary');
      expect(row.formattedAmount, '+3,200.00');
      expect(row.formattedShare, '100.0%');
      harness.viewModel.selectSlot(11);
      await harness.settle();
      expect(harness.ready.periodSummary, same(periodSummary));
      expect(harness.ready.breakdown, isA<TrendsEmptyBreakdown>());
      expect(harness.ready.breakdown.total, Decimal.zero);
    },
  );

  group('whole-period presentation', () {
    test('rows, total and header come from the summary rather than the selected period', () async {
      final harness = await readyHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
      );
      harness.viewModel.selectSlot(9);
      await harness.settle();
      final ready = harness.ready;
      final summary = ready.periodSummary.breakdown;
      final whole = ready.wholePeriod;

      expect(whole.breakdown.total, summary.total);
      expect(whole.breakdown.rows.map((row) => row.amount), [
        for (final row in summary.rows) row.amount,
      ]);
      expect(whole.breakdown.total, isNot(ready.breakdown.total));
      expect(whole.header.range, ready.period.rangeLabel);
      expect(whole.header.title, 'Expense breakdown');
      expect(whole.header.total, '-S\$1,589.50');
    });

    test(
      'rows match the shared row projection and current preferences',
      () async {
        final preferences = settings.DisplayPreferences(
          breakdownLevel: settings.BreakdownLevel.subcategories,
          breakdownChart: settings.BreakdownChart.categoryMap,
          chartColours: settings.ChartColours.contrasting,
        );
        final ledger = seededTrendsLedger(_today);
        final harness = TrendsHarness(
          ledger: ledger,
          today: _today,
          preferences: preferences,
        );
        await harness.settle();
        final whole = harness.ready.wholePeriod.breakdown;
        final direct = whole.rows.singleWhere((row) => row.isDirect);

        expect(whole.chart, settings.BreakdownChart.categoryMap);
        expect(whole.level, settings.BreakdownLevel.subcategories);
        expect(whole.colours, settings.ChartColours.contrasting);
        expect(direct.name, 'Direct to Groceries');
        expect(direct.parentContext, 'Groceries');
        expect(direct.savedHex, '#34C759');
        expect(direct.navigationTarget?.initialDate, whole.period);
        expect(whole.period, DateTime.utc(2026, 10));
      },
    );

    test('income uses plus-signed amounts and income wording', () async {
      final harness = await readyHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
      );
      harness.viewModel.setKind(TrendsKind.income);
      await harness.settle();
      final whole = harness.ready.wholePeriod;

      expect(whole.header.title, 'Income breakdown');
      expect(whole.header.total, startsWith('+S\$'));
      expect(whole.breakdown.rows.first.formattedAmount, startsWith('+'));
      expect(
        whole.insights.observations.first.title,
        'Largest income category',
      );
    });

    test(
      'a kind without records has an empty whole-period breakdown',
      () async {
        final ledger = emptyTrendsLedger();
        addTrendsEntry(ledger, '-10', DateTime.utc(2026, 10, 2));
        final harness = await readyHarness(ledger: ledger, today: _today);
        harness.viewModel.setKind(TrendsKind.income);
        await harness.settle();
        final whole = harness.ready.wholePeriod;

        expect(whole.breakdown, isA<TrendsEmptyBreakdown>());
        expect(whole.breakdown.total, Decimal.zero);
      },
    );
  });

  group('insights', () {
    test(
      'month mode reports the largest category and highest complete month',
      () async {
        final harness = await readyHarness(
          ledger: seededTrendsLedger(_today),
          today: _today,
        );
        final ready = harness.ready;
        final summary = ready.periodSummary as MonthTrendsPeriod;
        final highest = summary.highestMonth!;
        final observations = ready.wholePeriod.insights.observations;

        expect(observations, hasLength(2));
        expect(observations[0].title, 'Largest expense category');
        expect(
          observations[0].value,
          '${ready.wholePeriod.breakdown.rows.first.name} - '
          '${ready.wholePeriod.breakdown.rows.first.formattedShare}',
        );
        expect(observations[1].title, 'Highest spending month');
        expect(
          observations[1].value,
          '${formatMonthNameYear(highest.month)}: '
          '${formatSignedMoney(highest.total, kind: AmountKind.expense)}',
        );
        expect(ready.wholePeriod.insights.emptyMessage, isNull);
      },
    );

    test('year mode labels the highest complete year', () async {
      final ledger = emptyTrendsLedger();
      addTrendsEntry(ledger, '-10', DateTime.utc(2024, 3, 2));
      addTrendsEntry(ledger, '-40', DateTime.utc(2025, 3, 2));
      addTrendsEntry(ledger, '-5', DateTime.utc(2026, 3, 2));
      final harness = await readyHarness(ledger: ledger, today: _today);
      harness.viewModel.setMode(TrendsMode.year);
      await harness.settle();
      final observations = harness.ready.wholePeriod.insights.observations;

      expect(observations.last.title, 'Highest spending year');
      expect(observations.last.value, '2025: -S\$40.00');
    });

    test(
      'income year shows the highest complete year with a plus sign',
      () async {
        final ledger = emptyTrendsLedger();
        addTrendsEntry(ledger, '25', DateTime.utc(2024, 3, 2));
        addTrendsEntry(ledger, '90', DateTime.utc(2025, 3, 2));
        addTrendsEntry(ledger, '5', DateTime.utc(2026, 3, 2));
        final harness = await readyHarness(ledger: ledger, today: _today);
        harness.viewModel.setKind(TrendsKind.income);
        harness.viewModel.setMode(TrendsMode.year);
        await harness.settle();
        final observations = harness.ready.wholePeriod.insights.observations;

        expect(observations.last.title, 'Highest income year');
        expect(observations.last.value, '2025: +S\$90.00');
      },
    );

    test('an unavailable highest period is omitted', () async {
      final ledger = emptyTrendsLedger();
      addTrendsEntry(ledger, '-10', DateTime.utc(2026, 10, 2));
      final harness = await readyHarness(ledger: ledger, today: _today);
      final insights = harness.ready.wholePeriod.insights;

      expect(
        (harness.ready.periodSummary as MonthTrendsPeriod).highestMonth,
        isNull,
      );
      expect(insights.observations.map((item) => item.title), [
        'Largest expense category',
      ]);
      expect(insights.emptyMessage, isNull);
    });

    test('no observations show Not enough data', () async {
      final ledger = emptyTrendsLedger();
      addTrendsEntry(ledger, '-10', DateTime.utc(2026, 10, 2));
      final harness = await readyHarness(ledger: ledger, today: _today);
      harness.viewModel.setKind(TrendsKind.income);
      await harness.settle();
      final insights = harness.ready.wholePeriod.insights;

      expect(insights.observations, isEmpty);
      expect(insights.emptyMessage, 'Not enough data');
    });
  });

  test(
    'year includes after-today and December entries with matching headline',
    () async {
      final ledger = emptyTrendsLedger();
      addTrendsEntry(ledger, '-10', DateTime.utc(2026, 10, 2));
      addTrendsEntry(ledger, '-20', DateTime.utc(2026, 10, 30));
      addTrendsEntry(ledger, '-30', DateTime.utc(2026, 12, 31));
      addTrendsEntry(ledger, '-900', DateTime.utc(2027));
      final harness = await readyHarness(ledger: ledger, today: _today);
      expect(harness.ready.breakdown.total, Decimal.fromInt(30));
      harness.viewModel.setMode(TrendsMode.year);
      await harness.settle();
      final ready = harness.ready;
      final periodSummary = ready.periodSummary as YearTrendsPeriod;
      expect(ready.breakdown.period, DateTime.utc(2026));
      expect(ready.breakdown.total, Decimal.fromInt(60));
      expect(periodSummary.spread.slots, hasLength(3));
      expect(periodSummary.breakdown.total, Decimal.fromInt(60));
      expect(periodSummary.averages.completePeriodCount, 0);
      expect(ready.headline.amount, '-S\$60.00');
      expect(ready.bars[ready.selectedIndex].value, 60);
      expect(ready.usual, isNull);
      expect(ready.breakdown.rows.single.navigationTarget?.isYearRange, isTrue);
    },
  );

  test(
    'preferences update reactively without changing intent or unrelated fields',
    () async {
      SharedPreferences.setMockInitialValues({});
      final harness = await readyHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
      );
      final before = harness.intent;
      final notifier = harness.container.read(
        displayPreferencesProvider.notifier,
      );
      final preferences = settings.DisplayPreferences(
        breakdownLevel: settings.BreakdownLevel.subcategories,
        breakdownChart: settings.BreakdownChart.categoryMap,
        chartColours: settings.ChartColours.themeShades,
      );
      await notifier.replace(preferences);
      await harness.settle();
      final breakdown = harness.ready.breakdown;
      expect(breakdown.level, settings.BreakdownLevel.subcategories);
      expect(breakdown.chart, settings.BreakdownChart.categoryMap);
      expect(breakdown.colours, settings.ChartColours.themeShades);
      expect(breakdown.rows.length, 5);
      expect(harness.intent, before);
      await notifier.replace(
        preferences.copyWith(appearance: settings.Appearance.dark),
      );
      await harness.settle();
      expect(identical(harness.ready.breakdown, breakdown), isTrue);
    },
  );

  test(
    'metadata snapshot updates names and saved hex after coherent mutation',
    () async {
      final ledger = seededTrendsLedger(_today);
      final harness = await readyHarness(ledger: ledger, today: _today);
      final original = harness.ready.breakdown;
      final dining = ledger.state.categories.values.singleWhere(
        (category) => category.name == 'Dining',
      );
      ledger.commands.updateCategory(
        TransactionCategory(
          id: dining.id,
          name: 'Meals',
          kind: dining.kind,
          colorHex: '#ABCDEF',
          includeInAnalysis: dining.includeInAnalysis,
          parentID: dining.parentID,
          symbol: dining.symbol,
        ),
      );
      await harness.settle();
      expect(harness.ready.breakdown.rows.first.name, 'Meals');
      expect(harness.ready.breakdown.rows.first.savedHex, '#ABCDEF');
      expect(harness.ready.breakdown.sourceRevision, ledger.revision);
      expect(original.rows.first.name, 'Dining');
      expect(original.rows.first.savedHex, '#FF9500');
    },
  );

  test(
    'unresolved IDs, null and synthetic buckets remain separate and ordered',
    () async {
      final setup = setupAnalysis(today: _today);
      final ledger = setup.ledger;
      ledger.commands.addAccount(
        Account(
          id: checkingSourceID,
          name: 'Checking',
          type: AccountType.checking,
        ),
      );
      ledger.commands.addCategory(
        TransactionCategory(
          id: foodCategoryID,
          name: 'Food',
          kind: CategoryKind.expense,
          colorHex: '#000000',
          includeInAnalysis: true,
          parentID: null,
          symbol: 'tag',
        ),
      );
      addTrendsEntry(ledger, '-1', _today);
      const unknownA = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
      const unknownB = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
      const synthetic = 'transfer-expense:savings';
      final items = [
        _item(unknownB, '10'),
        _item(null, '10'),
        _item(unknownA, '10'),
        _item(synthetic, '5'),
      ];
      await settle(setup.runner, ledger, items: items);
      final state = _project(setup.queries, ledger);
      expect(state, isTrendsReady);
      final body = state.valueOrNull;
      if (body is! TrendsReadyBody) return;
      final rows = body.breakdown.rows;
      final bucketIDValues = rows.map((row) => row.bucketID);
      expect(bucketIDValues, [unknownA, unknownB, null, synthetic]);
      final nameValues = rows.map((row) => row.name);
      expect(nameValues, [
        'Uncategorized',
        'Uncategorized',
        'Uncategorized',
        'Savings transfers',
      ]);
      final savedHexValues = rows.map((row) => row.savedHex);
      expect(savedHexValues, everyElement(isNull));
      final targets = rows.map((row) => row.navigationTarget?.mainID);
      expect(targets, [unknownA, unknownB, null, null]);
      expect(rows.first.mainBucketID, unknownA);
      expect(rows.first.amount, Decimal.fromInt(10));
      expect(rows.first.sharePercent, Decimal.parse('28.6'));
    },
  );

  test('initial, retained refresh, failure and retry preserve truthful body and intent', () async {
    final ledger = emptyTrendsLedger();
    addTrendsEntry(ledger, '-10', _today);
    final runner = ManualRunner();
    final harness = TrendsHarness(
      ledger: ledger,
      today: _today,
      runner: runner.call,
    );
    await harness.settle();
    expect(harness.body, const SectionLoading<TrendsBody>());
    await settle(runner, ledger);
    expect(harness.ready.breakdown.total, Decimal.fromInt(10));
    final intent = harness.intent;
    final queries = harness.container.read(analysisQueriesProvider)!;
    final previous = _readBreakdown(queries);
    addTrendsEntry(ledger, '-20', _today);
    await harness.settle();
    expect(_readBreakdown(queries).value, previous.value);
    expect(harness.body, const SectionLoading<TrendsBody>());
    runner.pending.last.completeError(StateError('failed'));
    await harness.settle();
    expect(harness.body, const SectionFailed<TrendsBody>());
    harness.viewModel.retry();
    await harness.settle();
    expect(harness.body, const SectionLoading<TrendsBody>());
    await settle(runner, ledger);
    expect(harness.ready.breakdown.total, Decimal.fromInt(30));
    expect(harness.intent, intent);
  });

  test('breakdown alone gates failure, missing and stale revisions, pending and ready-null', () async {
    final fixture = await _scripted();
    final real = _readBreakdown(fixture.queries);
    final revision = fixture.ledger.revision;
    final cases = _gateCases(real.value, revision);
    for (final (read, matcher) in cases) {
      fixture.queries.replacement = read;
      expect(_project(fixture.queries, fixture.ledger), matcher);
    }
    fixture.queries.replacement = null;
    expect(_project(fixture.queries, fixture.ledger), isTrendsReady);
  });

  test(
    'inconsistent breakdown identity, total and empty rows produce errors',
    () async {
      final fixture = await _scripted();
      final real = _readBreakdown(fixture.queries).value!;
      final badValues = _inconsistentPayloads(real);
      for (final value in badValues) {
        fixture.queries.replacement = _result(
          value,
          AnalysisQueryState.ready,
          fixture.ledger.revision,
        );
        expect(
          _project(fixture.queries, fixture.ledger),
          const SectionFailed<TrendsBody>(),
        );
      }
    },
  );
  test(
    'breakdown row amounts must reconcile with the unchanged total',
    () async {
      final fixture = await _scripted();
      final real = _readBreakdown(fixture.queries).value;
      expect(real, isNotNull);
      if (real == null) return;
      final row = _rowPayload(real.rows.single, amount: Decimal.fromInt(9));
      final value = _payload(real, rows: [row]);
      expect(value.total, real.total);
      fixture.queries.replacement = _result(
        value,
        AnalysisQueryState.ready,
        fixture.ledger.revision,
      );
      expect(
        _project(fixture.queries, fixture.ledger),
        const SectionFailed<TrendsBody>(),
      );
    },
  );

  test('breakdown row shares must reconcile to 100 percent', () async {
    final fixture = await _scripted();
    final real = _readBreakdown(fixture.queries).value;
    expect(real, isNotNull);
    if (real == null) return;
    final row = _rowPayload(
      real.rows.single,
      sharePercent: Decimal.fromInt(99),
    );
    final value = _payload(real, rows: [row]);
    fixture.queries.replacement = _result(
      value,
      AnalysisQueryState.ready,
      fixture.ledger.revision,
    );
    expect(
      _project(fixture.queries, fixture.ledger),
      const SectionFailed<TrendsBody>(),
    );
  });

  test('year breakdown window mismatch produces an error', () async {
    final fixture = await _scripted();
    final context = TrendsContext(currentMonth: monthSerial(_today));
    final intent = TrendsIntent.initial(_today)
        .withMode(TrendsMode.year, context);
    final real = fixture.queries
        .read(
          CategoryBreakdownQuery(
            period: DateTime.utc(2026),
            mode: AnalysisPeriodMode.year,
            kind: CategoryKind.expense,
            level: analysis.BreakdownLevel.categories,
          ),
        )
        .value;
    expect(real, isNotNull);
    if (real == null) return;
    final window = DateRange(DateTime.utc(2026), DateTime.utc(2026, 12));
    final value = _payload(real, window: window);
    fixture.queries.replacement = _result(
      value,
      AnalysisQueryState.ready,
      fixture.ledger.revision,
    );
    final body = _project(fixture.queries, fixture.ledger, intent: intent);
    expect(body, const SectionFailed<TrendsBody>());
  });

  test(
    'breakdown reads wait for day alignment and honor a historical selection',
    () async {
      final fixture = await _scripted();
      final tomorrow = DateTime.utc(2026, 10, 4);
      expect(
        _project(fixture.queries, fixture.ledger, today: tomorrow),
        const SectionLoading<TrendsBody>(),
      );
      expect(fixture.queries.breakdownReads, isEmpty);
      fixture.queries.setToday(tomorrow);
      final oldMonth = monthSerial(DateTime.utc(2020));
      final intent = TrendsIntent(
        kind: TrendsKind.expense,
        mode: TrendsMode.month,
        spreadEnd: oldMonth,
        selected: oldMonth,
        rememberedMonth: 1,
        followsCurrent: false,
      );
      final body = _project(
        fixture.queries,
        fixture.ledger,
        today: tomorrow,
        intent: intent,
      );
      expect(body, isTrendsReady);
      final ready = body.valueOrNull;
      if (ready is! TrendsReadyBody) return;
      final effective = DateTime.utc(2020, 1);
      expect(fixture.queries.breakdownReads, [effective]);
      expect(ready.breakdown.period, effective);
      expect(ready.breakdown.total, Decimal.zero);
      expect(intent.selected, oldMonth);
    },
  );

  test('empty ledger still requires a coherent non-null breakdown', () async {
    final fixture = await _scripted(empty: true);
    expect(_project(fixture.queries, fixture.ledger), isTrendsEmpty);
    final real = _readBreakdown(fixture.queries);
    fixture.queries.replacement = _result(
      null,
      AnalysisQueryState.ready,
      fixture.ledger.revision,
    );
    expect(
      _project(fixture.queries, fixture.ledger),
      const SectionFailed<TrendsBody>(),
    );
    fixture.queries.replacement = _result(
      real.value,
      AnalysisQueryState.failed,
      fixture.ledger.revision,
    );
    expect(
      _project(fixture.queries, fixture.ledger),
      const SectionFailed<TrendsBody>(),
    );
    fixture.queries.replacement = _result(
      real.value,
      AnalysisQueryState.ready,
      null,
    );
    expect(
      _project(fixture.queries, fixture.ledger),
      const SectionLoading<TrendsBody>(),
    );
  });

  test(
    'deletion to empty and old completion cannot publish mixed revisions',
    () async {
      final ledger = emptyTrendsLedger();
      final id = addTrendsEntry(ledger, '-10', _today);
      final runner = ManualRunner();
      final harness = TrendsHarness(
        ledger: ledger,
        today: _today,
        runner: runner.call,
      );
      await harness.settle();
      await settle(runner, ledger);
      final beforeDelete = runner.pending.length;
      ledger.commands.deleteEntry(id);
      final emptyItems = Accounting.analysisItems(ledger.state);
      await harness.settle();
      expect(harness.body, const SectionLoading<TrendsBody>());
      addTrendsEntry(ledger, '-20', _today);
      await harness.settle();
      runner.pending[beforeDelete].complete(emptyItems);
      await harness.settle();
      expect(harness.body, const SectionLoading<TrendsBody>());
      await settle(runner, ledger);
      expect(harness.ready.breakdown.total, Decimal.fromInt(20));
      final next = runner.pending.length;
      addTrendsEntry(ledger, '-30', _today);
      final olderItems = Accounting.analysisItems(ledger.state);
      addTrendsEntry(ledger, '-40', _today);
      await settle(runner, ledger);
      expect(harness.ready.breakdown.total, Decimal.fromInt(90));
      runner.pending[next].complete(olderItems);
      await harness.settle();
      expect(harness.ready.breakdown.total, Decimal.fromInt(90));
      expect(harness.ready.breakdown.sourceRevision, ledger.revision);
    },
  );

  test(
    'latest level kind and period win while computation is pending',
    () async {
      SharedPreferences.setMockInitialValues({});
      final ledger = seededTrendsLedger(_today);
      final runner = ManualRunner();
      final harness = TrendsHarness(
        ledger: ledger,
        today: _today,
        runner: runner.call,
      );
      await harness.settle();
      harness.viewModel.setKind(TrendsKind.income);
      harness.viewModel.setMode(TrendsMode.year);
      harness.viewModel.selectSlot(1);
      final preferences = settings.DisplayPreferences(
        breakdownLevel: settings.BreakdownLevel.subcategories,
      );
      await harness.container
          .read(displayPreferencesProvider.notifier)
          .replace(preferences);
      await harness.settle();
      expect(harness.body, const SectionLoading<TrendsBody>());
      await settle(runner, ledger);
      final breakdown = harness.ready.breakdown;
      expect(breakdown.kind, CategoryKind.income);
      expect(breakdown.mode, TrendsMode.year);
      expect(breakdown.level, settings.BreakdownLevel.subcategories);
      expect(breakdown.period, DateTime.utc(2025));
      expect(breakdown, isA<TrendsEmptyBreakdown>());
    },
  );
}

AnalysisItem _item(String? id, String amount) => AnalysisItem(
  kind: CategoryKind.expense,
  amount: Decimal.parse(amount),
  date: _today,
  bucketID: id,
);

const _preferences = (
  chart: settings.BreakdownChart.donut,
  level: settings.BreakdownLevel.categories,
  colours: settings.ChartColours.categoryColours,
);

SectionState<TrendsBody> _project(
  AnalysisQueries queries,
  Ledger ledger, {
  DateTime? today,
  TrendsIntent? intent,
}) => projectTrends(
  queries: queries,
  intent: intent ?? TrendsIntent.initial(_today),
  today: today ?? _today,
  ledgerRevision: ledger.revision,
  categories: const {},
  preferences: _preferences,
);

AnalysisQueryResult<analysis.PeriodBreakdown> _readBreakdown(
  AnalysisQueries queries,
) => queries.read(
  CategoryBreakdownQuery(
    period: DateTime.utc(2026, 10),
    mode: AnalysisPeriodMode.month,
    kind: CategoryKind.expense,
    level: analysis.BreakdownLevel.categories,
  ),
);

AnalysisQueryResult<analysis.PeriodBreakdown> _result(
  analysis.PeriodBreakdown? value,
  AnalysisQueryState state,
  int? revision,
) => AnalysisQueryResult(value: value, state: state, sourceRevision: revision);

analysis.PeriodBreakdown _payload(
  analysis.PeriodBreakdown real, {
  DateRange? window,
  CategoryKind? kind,
  analysis.BreakdownLevel? level,
  Decimal? total,
  List<analysis.BreakdownRow>? rows,
}) => analysis.PeriodBreakdown(
  window: window ?? real.window,
  kind: kind ?? real.kind,
  level: level ?? real.level,
  total: total ?? real.total,
  rows: rows ?? real.rows,
);

analysis.BreakdownRow _rowPayload(
  analysis.BreakdownRow real, {
  Decimal? amount,
  Decimal? sharePercent,
}) => analysis.BreakdownRow(
  bucketID: real.bucketID,
  mainBucketID: real.mainBucketID,
  isDirect: real.isDirect,
  amount: amount ?? real.amount,
  sharePercent: sharePercent ?? real.sharePercent,
);

class _BreakdownQueries extends AnalysisQueries {
  _BreakdownQueries({
    required super.ledger,
    required super.cache,
    required super.today,
  });
  AnalysisQueryResult<analysis.PeriodBreakdown>? replacement;
  final List<DateTime> breakdownReads = [];

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    if (query case CategoryBreakdownQuery(:final window)) {
      breakdownReads.add(window.start);
      final fixed = replacement as AnalysisQueryResult<T>?;
      if (fixed != null) return fixed;
    }
    return super.read(query);
  }
}

Future<({Ledger ledger, _BreakdownQueries queries})> _scripted({
  bool empty = false,
}) async {
  final ledger = emptyTrendsLedger();
  if (!empty) addTrendsEntry(ledger, '-10', _today);
  final cache = AnalysisCache(runner: syncComputeRunner);
  final queries = _BreakdownQueries(
    ledger: ledger,
    cache: cache,
    today: _today,
  );
  addTearDown(() async {
    queries.dispose();
    cache.dispose();
  });
  await pumpEventQueue();
  return (ledger: ledger, queries: queries);
}

List<(AnalysisQueryResult<analysis.PeriodBreakdown>, SectionState<TrendsBody>)>
_gateCases(analysis.PeriodBreakdown? value, int revision) {
  return <
    (AnalysisQueryResult<analysis.PeriodBreakdown>, SectionState<TrendsBody>)
  >[
    (
      _result(value, AnalysisQueryState.failed, revision),
      const SectionFailed<TrendsBody>(),
    ),
    (
      _result(value, AnalysisQueryState.loading, revision),
      const SectionLoading<TrendsBody>(),
    ),
    (
      _result(value, AnalysisQueryState.ready, null),
      const SectionLoading<TrendsBody>(),
    ),
    (
      _result(value, AnalysisQueryState.ready, revision - 1),
      const SectionLoading<TrendsBody>(),
    ),
    (
      _result(null, AnalysisQueryState.ready, revision),
      const SectionFailed<TrendsBody>(),
    ),
  ];
}

List<analysis.PeriodBreakdown> _inconsistentPayloads(
  analysis.PeriodBreakdown real,
) {
  return [
    _payload(
      real,
      window: DateRange(DateTime.utc(2026, 9), DateTime.utc(2026, 10)),
    ),
    _payload(real, kind: CategoryKind.income),
    _payload(real, level: analysis.BreakdownLevel.subcategories),
    _payload(real, total: Decimal.fromInt(999)),
    _payload(real, rows: []),
  ];
}

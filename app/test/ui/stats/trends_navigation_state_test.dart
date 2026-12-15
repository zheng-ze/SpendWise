import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_view_model.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';

import '../../ledger/analysis_test_support.dart';
import 'trends_test_support.dart';

final _today = DateTime.utc(2026, 10, 3);
final _itemDate = DateTime.utc(2026, 10, 2);

const _unknownBucket = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _syntheticBucket = 'transfer-expense:savings';
const _itemAmount = '10';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _travelID = '77777777-7777-7777-7777-777777777777';

CategoryDetailArgs _requested(TrendsStep step) {
  if (step is TrendsCategoryDetailRequested) return step.args;
  throw StateError('Expected a category detail request, found $step');
}

void _addDining(Ledger ledger, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      amount: Decimal.fromInt(-5),
      name: 'Dinner',
      sourceID: ledger.state.activeAccounts.first.id,
      categoryID: _categoryID(ledger, 'Dining'),
      date: date,
    ),
  );
}

void _addTravel(Ledger ledger, String amount, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      amount: Decimal.parse(amount),
      name: 'Travel',
      sourceID: ledger.state.activeAccounts.first.id,
      categoryID: _travelID,
      date: date,
    ),
  );
}

Ledger _rankedLedger() {
  final ledger = emptyTrendsLedger();
  ledger.commands.addCategory(
    TransactionCategory(
      id: _travelID,
      name: 'Travel',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  addTrendsEntry(ledger, '-100', DateTime.utc(2026, 7, 2));
  _addTravel(ledger, '-50', DateTime.utc(2026, 7, 3));
  addTrendsEntry(ledger, '-10', _today);
  _addTravel(ledger, '-50', DateTime.utc(2026, 10, 2));
  return ledger;
}

String _categoryID(Ledger ledger, String name) =>
    ledger.state.categories.values.singleWhere((c) => c.name == name).id;

AnalysisItem _item(String? bucketID) => AnalysisItem(
  kind: CategoryKind.expense,
  amount: Decimal.parse(_itemAmount),
  date: _itemDate,
  bucketID: bucketID,
);

Future<TrendsHarness> _controlled(List<String?> buckets) async {
  final ledger = emptyTrendsLedger();
  addTrendsEntry(ledger, '-1', _today);
  final items = [for (final bucket in buckets) _item(bucket)];
  final harness = TrendsHarness(
    ledger: ledger,
    today: _today,
    runner: (_) async => items,
  );
  await harness.settle();
  return harness;
}

Future<TrendsHarness> _seeded({DisplayPreferences? preferences}) async {
  final harness = TrendsHarness(
    ledger: seededTrendsLedger(_today),
    today: _today,
    preferences: preferences,
  );
  await harness.settle();
  return harness;
}

void main() {
  group('category detail requests', () {
    test('a ranked row requests the unchanged detail args', () async {
      final harness = await _seeded();
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(0);

      expect(
        _requested(steps.single),
        CategoryDetailArgs(
          mainID: _categoryID(harness.ledger, 'Dining'),
          kind: CategoryKind.expense,
          isYearRange: false,
          initialDate: DateTime.utc(2026, 10),
        ),
      );
    });

    test(
      'whole-period requests resolve against the whole-period ranking',
      () async {
        final harness = TrendsHarness(ledger: _rankedLedger(), today: _today);
        await harness.settle();
        expect(harness.ready.breakdown.rows.first.mainBucketID, _travelID);
        expect(
          harness.ready.wholePeriod.breakdown.rows.first.mainBucketID,
          _foodID,
        );
        final steps = harness.recordSteps();

        harness.viewModel.requestCategoryDetail(
          0,
          source: TrendsCategoryDetailSource.wholePeriod,
        );

        expect(
          _requested(steps.single),
          CategoryDetailArgs(
            mainID: _foodID,
            kind: CategoryKind.expense,
            isYearRange: false,
            initialDate: DateTime.utc(2026, 10),
          ),
        );
        expect(harness.intent.selected, monthSerial(_today));

        harness.viewModel.requestCategoryDetail(0);

        expect(_requested(steps.steps.last).mainID, _travelID);
      },
    );

    test('income and year mode map into the args', () async {
      final harness = await _seeded();
      harness.viewModel.setKind(CategoryKind.income);
      harness.viewModel.setMode(AnalysisPeriodMode.year);
      await harness.settle();
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(0);

      expect(
        _requested(steps.single),
        CategoryDetailArgs(
          mainID: _categoryID(harness.ledger, 'Salary'),
          kind: CategoryKind.income,
          isYearRange: true,
          initialDate: DateTime.utc(2026),
        ),
      );
    });

    test('the args carry the effective selected period', () async {
      final harness = await _seeded();
      _addDining(harness.ledger, DateTime.utc(2026, 7, 10));
      await harness.settle();
      final july = harness.ready.bars.indexWhere(
        (bar) => bar.semanticLabel == 'July 2026',
      );
      harness.viewModel.selectSlot(july);
      await harness.settle();
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(0);

      expect(_requested(steps.single).initialDate, DateTime.utc(2026, 7));
    });

    test('whole-period requests use the effective selected year', () async {
      final harness = TrendsHarness(ledger: _rankedLedger(), today: _today);
      await harness.settle();
      harness.viewModel.setMode(AnalysisPeriodMode.year);
      await harness.settle();
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(
        0,
        source: TrendsCategoryDetailSource.wholePeriod,
      );

      expect(
        _requested(steps.single),
        CategoryDetailArgs(
          mainID: _foodID,
          kind: CategoryKind.expense,
          isYearRange: true,
          initialDate: DateTime.utc(2026),
        ),
      );
    });

    test('subcategory and Direct rows open their main category', () async {
      final harness = await _seeded(
        preferences: DisplayPreferences(
          breakdownLevel: BreakdownLevel.subcategories,
        ),
      );
      final groceries = _categoryID(harness.ledger, 'Groceries');
      final rows = harness.ready.breakdown.rows;
      final children = [
        for (final (index, row) in rows.indexed)
          if (row.parentContext == 'Groceries') index,
      ];

      final steps = harness.recordSteps();

      expect(children, hasLength(3));
      for (final index in children) {
        harness.viewModel.requestCategoryDetail(index);
      }
      expect(steps.steps, hasLength(children.length));
      expect([
        for (final step in steps.steps) _requested(step).mainID,
      ], everyElement(groceries));
    });

    test('Uncategorized and synthetic buckets are inert', () async {
      final harness = await _controlled([null, _syntheticBucket]);
      final steps = harness.recordSteps();

      final count = harness.ready.breakdown.rows.length;
      for (var index = 0; index < count; index++) {
        harness.viewModel.requestCategoryDetail(index);
        harness.viewModel.requestCategoryDetail(
          index,
          source: TrendsCategoryDetailSource.wholePeriod,
        );
      }

      expect(harness.ready.breakdown.rows, hasLength(2));
      expect(steps.steps, isEmpty);
    });

    test('an unresolved non-null bucket stays navigable', () async {
      final harness = await _controlled([null, _unknownBucket]);
      final rows = harness.ready.breakdown.rows;
      final index = rows.indexWhere((row) => row.bucketID == _unknownBucket);
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(index);

      expect(rows[index].name, 'Uncategorized');
      expect(_requested(steps.single).mainID, _unknownBucket);
    });

    test('invalid indices are ignored', () async {
      final harness = await _seeded();
      final count = harness.ready.breakdown.rows.length;
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(-1);
      harness.viewModel.requestCategoryDetail(count);
      harness.viewModel.requestCategoryDetail(
        harness.ready.wholePeriod.breakdown.rows.length,
        source: TrendsCategoryDetailSource.wholePeriod,
      );

      expect(steps.steps, isEmpty);
    });

    test('requests outside ready data are ignored', () async {
      final runner = ManualRunner();
      final harness = TrendsHarness(
        ledger: seededTrendsLedger(_today),
        today: _today,
        runner: runner.call,
      );
      await harness.settle();
      expect(harness.body, const SectionLoading<TrendsBody>());
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(0);
      harness.viewModel.requestCategoryDetail(
        0,
        source: TrendsCategoryDetailSource.wholePeriod,
      );

      expect(steps.steps, isEmpty);
    });

    test('a request after disposal is ignored', () async {
      final harness = await _seeded();
      final viewModel = harness.viewModel;
      harness.dispose();

      expect(() => viewModel.requestCategoryDetail(0), returnsNormally);
    });
  });

  group('step channel', () {
    test('a data refresh emits no step', () async {
      SharedPreferences.setMockInitialValues({});
      final harness = await _seeded();
      final steps = harness.recordSteps();

      await harness.setToday(DateTime.utc(2026, 10, 4));
      await harness.container
          .read(displayPreferencesProvider.notifier)
          .replace(
            DisplayPreferences(breakdownChart: BreakdownChart.categoryMap),
          );
      await harness.settle();
      _addDining(harness.ledger, _today);
      await harness.settle();

      expect(steps.steps, isEmpty);
    });

    test('emitting with no listener is dropped and not replayed', () async {
      final harness = await _seeded();

      expect(() => harness.viewModel.requestCategoryDetail(0), returnsNormally);
      final steps = harness.recordSteps();
      await harness.settle();

      expect(steps.steps, isEmpty);
    });

    test('a repeated request emits a step each time', () async {
      final harness = await _seeded();
      final steps = harness.recordSteps();

      harness.viewModel.requestCategoryDetail(0);
      harness.viewModel.requestCategoryDetail(0);

      expect(steps.steps, hasLength(2));
      expect(steps.steps, everyElement(isA<TrendsCategoryDetailRequested>()));
    });
  });
}

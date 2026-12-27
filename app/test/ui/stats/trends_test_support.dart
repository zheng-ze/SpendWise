import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/breakdown_preferences_provider.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';
import 'package:spendwise/ui/stats/trends_screen.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';
import 'package:test_support/test_support.dart';

import '../../support/ledger_overrides.dart';
import '../../support/step_recorder.dart';

const checkingSourceID = '11111111-1111-1111-1111-111111111111';
const foodCategoryID = '33333333-3333-3333-3333-333333333333';
const payCategoryID = '44444444-4444-4444-4444-444444444444';
const hiddenCategoryID = '66666666-6666-6666-6666-666666666666';

BreakdownPreferences trendsPreferences({
  BreakdownChart chart = BreakdownChart.donut,
  BreakdownLevel level = BreakdownLevel.categories,
  ChartColours colours = ChartColours.categoryColours,
}) => (chart: chart, level: level, colours: colours);

class TrendsPreferences extends Notifier<BreakdownPreferences> {
  new(this._initial);

  final BreakdownPreferences _initial;

  @override
  BreakdownPreferences build() => _initial;

  BreakdownPreferences get value => state;

  set value(BreakdownPreferences next) => state = next;
}

final trendsPreferencesFixture =
    NotifierProvider<TrendsPreferences, BreakdownPreferences>(
      () => TrendsPreferences(trendsPreferences()),
    );

List<Override> trendsPreferenceOverrides(BreakdownPreferences? initial) => [
  if (initial != null)
    trendsPreferencesFixture.overrideWith(() => TrendsPreferences(initial)),
  breakdownPreferencesProvider.overrideWith(
    (ref) => ref.watch(trendsPreferencesFixture),
  ),
];

Ledger emptyTrendsLedger() {
  final ledger = Ledger();
  ledger.commands.addAccount(
    testAccount(
      id: checkingSourceID,
      name: 'Checking',
      type: AccountType.checking,
    ),
  );
  [
    testCategory(id: foodCategoryID, name: 'Food'),
    testCategory(id: payCategoryID, name: 'Pay', kind: CategoryKind.income),
    testCategory(
      id: hiddenCategoryID,
      name: 'Hidden',
      includeInAnalysis: false,
    ),
  ].forEach(ledger.commands.addCategory);
  return ledger;
}

String addTrendsEntry(
  Ledger ledger,
  String amount,
  DateTime date, {
  String? categoryID,
}) {
  final id = newID();
  final category =
      categoryID ?? (amount.startsWith('-') ? foodCategoryID : payCategoryID);
  ledger.commands.addEntry(
    testEntry(
      id: id,
      amount: Decimal.parse(amount),
      sourceID: checkingSourceID,
      categoryID: category,
      date: date,
    ),
  );
  return id;
}

Ledger seededTrendsLedger(DateTime today) {
  final state = LedgerState();
  buildSeed(state, today: today);
  return Ledger(state: state);
}

class TrendsHarness {
  new({
    required this.ledger,
    required this.today,
    AnalysisRunner? runner,
    BreakdownPreferences? preferences,
    AnalysisReadsNotifier Function() analysis = AnalysisQueriesNotifier.new,
    List<Override> overrides = const [],
  }) {
    container = ProviderContainer(
      overrides: [
        ...trendsPreferenceOverrides(preferences),
        ...ledgerOverrides(ledger),
        ...analysisBindings(notifier: analysis),
        clockProvider.overrideWithValue(() => today),
        analysisComputeRunnerProvider.overrideWithValue(
          runner ?? syncComputeRunner,
        ),
        ...overrides,
      ],
    );
    addTearDown(dispose);
    container.listen(trendsIntentProvider, (_, _) {});
    container.listen(trendsViewModelProvider, (_, _) {});
  }

  final Ledger ledger;
  late final ProviderContainer container;
  DateTime today;

  TrendsViewModel get viewModel =>
      container.read(trendsViewModelProvider.notifier);

  TrendsIntent get intent => container.read(trendsIntentProvider);

  SectionState<TrendsBody> get body =>
      container.read(trendsViewModelProvider).requireValue.body;

  StepRecorder<TrendsStep> recordSteps() =>
      StepRecorder(container.read(trendsViewModelProvider.notifier));

  TrendsReadyBody get ready => body.valueOrNull! as TrendsReadyBody;

  bool _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    container.dispose();
  }

  Future<void> settle() => pumpEventQueue();

  Future<void> setToday(DateTime next) async {
    today = next;
    container.invalidate(todayProvider);
    await settle();
  }
}

Future<TrendsHarness> readyHarness({
  required Ledger ledger,
  required DateTime today,
}) async {
  final harness = TrendsHarness(ledger: ledger, today: today);
  await harness.settle();
  return harness;
}

const trendsPhoneSize = Size(320, 760);
const trendsShortPhoneSize = Size(320, 560);

Future<void> pumpTrends(
  WidgetTester tester, {
  required Ledger? ledger,
  required DateTime today,
  AnalysisRunner? runner,
  BreakdownPreferences? preferences,
  Widget home = const TrendsScreen(),
  Size size = trendsPhoneSize,
  Brightness brightness = Brightness.light,
  bool settle = true,
}) async {
  final container = ProviderContainer(
    overrides: [
      ...trendsPreferenceOverrides(preferences),
      ...ledgerOverrides(ledger),
      ...analysisBindings(),
      clockProvider.overrideWithValue(() => today),
      analysisComputeRunnerProvider.overrideWithValue(
        runner ?? syncComputeRunner,
      ),
    ],
  );
  addTearDown(container.dispose);
  await pumpTrendsApp(
    tester,
    container,
    home: home,
    size: size,
    brightness: brightness,
    settle: settle,
  );
}

Future<void> pumpTrendsApp(
  WidgetTester tester,
  ProviderContainer container, {
  Widget home = const TrendsScreen(),
  Size size = trendsPhoneSize,
  Brightness brightness = Brightness.light,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final app = MaterialApp(theme: buildSpendWiseTheme(brightness), home: home);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: app),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Matcher _readyTrends<T extends TrendsBody>() => isA<SectionReady<TrendsBody>>()
    .having((state) => state.value, 'value', isA<T>());

final Matcher isTrendsReady = _readyTrends<TrendsReadyBody>();
final Matcher isTrendsEmpty = _readyTrends<TrendsEmptyBody>();

import 'package:domain/domain.dart' show normalizedID;
import 'package:equatable/equatable.dart';

// MARK: - Appearance

enum Appearance {
  system('system'),
  light('light'),
  dark('dark');

  const Appearance(this.code);

  final String code;

  static Appearance fromCode(String? code) => switch (code) {
    'system' => system,
    'light' => light,
    'dark' => dark,
    _ => system,
  };
}

// MARK: - Overview Widgets

enum OverviewWidgetKind {
  today('today'),
  thisMonth('thisMonth'),
  recentEntries('recentEntries'),
  topCategories('topCategories'),
  cardStatement('cardStatement'),
  comingUp('comingUp'),
  accountBalances('accountBalances'),
  spendingOverTime('spendingOverTime'),
  savingsPocket('savingsPocket'),
  budgetWatch('budgetWatch'),
  insights('insights'),
  weekSoFar('weekSoFar'),
  safeToSpend('safeToSpend'),
  paceVsUsual('paceVsUsual'),
  subscriptions('subscriptions'),
  needsAttention('needsAttention');

  const OverviewWidgetKind(this.code);

  final String code;

  static OverviewWidgetKind? fromCode(String code) => switch (code) {
    'today' => today,
    'thisMonth' => thisMonth,
    'recentEntries' => recentEntries,
    'topCategories' => topCategories,
    'cardStatement' => cardStatement,
    'comingUp' => comingUp,
    'accountBalances' => accountBalances,
    'spendingOverTime' => spendingOverTime,
    'savingsPocket' => savingsPocket,
    'budgetWatch' => budgetWatch,
    'insights' => insights,
    'weekSoFar' => weekSoFar,
    'safeToSpend' => safeToSpend,
    'paceVsUsual' => paceVsUsual,
    'subscriptions' => subscriptions,
    'needsAttention' => needsAttention,
    _ => null,
  };
}

// MARK: - Breakdown Chart

enum BreakdownChart {
  donut('donut'),
  categoryMap('categoryMap');

  const BreakdownChart(this.code);

  final String code;

  static BreakdownChart fromCode(String? code) => switch (code) {
    'donut' => donut,
    'categoryMap' => categoryMap,
    _ => donut,
  };
}

// MARK: - Breakdown Level

enum BreakdownLevel {
  categories('categories'),
  subcategories('subcategories');

  const BreakdownLevel(this.code);

  final String code;

  static BreakdownLevel fromCode(String? code) => switch (code) {
    'categories' => categories,
    'subcategories' => subcategories,
    _ => categories,
  };
}

// MARK: - Chart Colours

enum ChartColours {
  categoryColours('categoryColours'),
  themeShades('themeShades'),
  contrasting('contrasting');

  const ChartColours(this.code);

  final String code;

  static ChartColours fromCode(String? code) => switch (code) {
    'categoryColours' => categoryColours,
    'themeShades' => themeShades,
    'contrasting' => contrasting,
    _ => categoryColours,
  };
}

// MARK: - Chosen Source IDs

class ChosenSourceIDs extends Equatable {
  ChosenSourceIDs([Set<String> ids = const {}])
    : ids = Set.unmodifiable(ids.map(normalizedID));

  final Set<String> ids;

  @override
  List<Object?> get props => [ids];
}

// MARK: - Preferences

class DisplayPreferences extends Equatable {
  DisplayPreferences({
    this.appearance = Appearance.system,
    List<OverviewWidgetKind> overviewWidgets = const [
      OverviewWidgetKind.needsAttention,
      OverviewWidgetKind.today,
      OverviewWidgetKind.thisMonth,
      OverviewWidgetKind.recentEntries,
      OverviewWidgetKind.cardStatement,
      OverviewWidgetKind.comingUp,
      OverviewWidgetKind.accountBalances,
      OverviewWidgetKind.budgetWatch,
      OverviewWidgetKind.insights,
      OverviewWidgetKind.spendingOverTime,
      OverviewWidgetKind.savingsPocket,
      OverviewWidgetKind.weekSoFar,
      OverviewWidgetKind.safeToSpend,
      OverviewWidgetKind.paceVsUsual,
      OverviewWidgetKind.subscriptions,
    ],
    this.breakdownChart = BreakdownChart.donut,
    this.breakdownLevel = BreakdownLevel.categories,
    this.chartColours = ChartColours.categoryColours,
    this.savingsPocketID,
    ChosenSourceIDs? accountBalanceIDs,
  }) : overviewWidgets = List.unmodifiable(overviewWidgets),
       accountBalanceIDs = accountBalanceIDs ?? ChosenSourceIDs();

  static final defaults = DisplayPreferences();

  final Appearance appearance;
  final List<OverviewWidgetKind> overviewWidgets;
  final BreakdownChart breakdownChart;
  final BreakdownLevel breakdownLevel;
  final ChartColours chartColours;
  final String? savingsPocketID;
  final ChosenSourceIDs accountBalanceIDs;

  DisplayPreferences copyWith({
    Appearance? appearance,
    List<OverviewWidgetKind>? overviewWidgets,
    BreakdownChart? breakdownChart,
    BreakdownLevel? breakdownLevel,
    ChartColours? chartColours,
    String? Function()? savingsPocketID,
    ChosenSourceIDs? accountBalanceIDs,
  }) {
    return DisplayPreferences(
      appearance: appearance ?? this.appearance,
      overviewWidgets: overviewWidgets ?? this.overviewWidgets,
      breakdownChart: breakdownChart ?? this.breakdownChart,
      breakdownLevel: breakdownLevel ?? this.breakdownLevel,
      chartColours: chartColours ?? this.chartColours,
      savingsPocketID: savingsPocketID == null
          ? this.savingsPocketID
          : savingsPocketID(),
      accountBalanceIDs: accountBalanceIDs ?? this.accountBalanceIDs,
    );
  }

  @override
  List<Object?> get props => [
    appearance,
    overviewWidgets,
    breakdownChart,
    breakdownLevel,
    chartColours,
    savingsPocketID,
    accountBalanceIDs,
  ];
}

import 'package:domain/domain.dart' show normalizedID;
import 'package:flutter/foundation.dart';

// MARK: - Appearance

enum Appearance {
  system('system'),
  light('light'),
  dark('dark');

  const Appearance(this.code);

  final String code;

  static Appearance decode(String? code) => Appearance.values.firstWhere(
    (value) => value.code == code,
    orElse: () => Appearance.system,
  );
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
  subscriptions('subscriptions');

  const OverviewWidgetKind(this.code);

  final String code;

  static OverviewWidgetKind? tryDecode(String code) => OverviewWidgetKind.values
      .where((value) => value.code == code)
      .firstOrNull;
}

// MARK: - Breakdown Chart

enum BreakdownChart {
  donut('donut'),
  categoryMap('categoryMap');

  const BreakdownChart(this.code);

  final String code;

  static BreakdownChart decode(String? code) =>
      BreakdownChart.values.firstWhere(
        (value) => value.code == code,
        orElse: () => BreakdownChart.donut,
      );
}

// MARK: - Breakdown Level

enum BreakdownLevel {
  categories('categories'),
  subcategories('subcategories');

  const BreakdownLevel(this.code);

  final String code;

  static BreakdownLevel decode(String? code) =>
      BreakdownLevel.values.firstWhere(
        (value) => value.code == code,
        orElse: () => BreakdownLevel.categories,
      );
}

// MARK: - Chart Colours

enum ChartColours {
  categoryColours('categoryColours'),
  themeShades('themeShades'),
  contrasting('contrasting');

  const ChartColours(this.code);

  final String code;

  static ChartColours decode(String? code) => ChartColours.values.firstWhere(
    (value) => value.code == code,
    orElse: () => ChartColours.categoryColours,
  );
}

// MARK: - Chosen Source IDs

@immutable
class ChosenSourceIDs {
  ChosenSourceIDs([Set<String> ids = const {}])
    : ids = Set.unmodifiable(ids.map(normalizedID));

  final Set<String> ids;

  @override
  bool operator ==(Object other) =>
      other is ChosenSourceIDs && setEquals(other.ids, ids);

  @override
  int get hashCode => Object.hashAllUnordered(ids);
}

// MARK: - Preferences

class DisplayPreferences {
  DisplayPreferences({
    this.appearance = Appearance.system,
    List<OverviewWidgetKind> overviewWidgets = const [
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
    ChosenSourceIDs? safeToSpendAccountIDs,
  }) : overviewWidgets = List.unmodifiable(overviewWidgets),
       accountBalanceIDs = accountBalanceIDs ?? ChosenSourceIDs(),
       safeToSpendAccountIDs = safeToSpendAccountIDs ?? ChosenSourceIDs();

  static final defaults = DisplayPreferences();

  final Appearance appearance;
  final List<OverviewWidgetKind> overviewWidgets;
  final BreakdownChart breakdownChart;
  final BreakdownLevel breakdownLevel;
  final ChartColours chartColours;
  final String? savingsPocketID;
  final ChosenSourceIDs accountBalanceIDs;
  final ChosenSourceIDs safeToSpendAccountIDs;

  DisplayPreferences copyWith({
    Appearance? appearance,
    List<OverviewWidgetKind>? overviewWidgets,
    BreakdownChart? breakdownChart,
    BreakdownLevel? breakdownLevel,
    ChartColours? chartColours,
    String? Function()? savingsPocketID,
    ChosenSourceIDs? accountBalanceIDs,
    ChosenSourceIDs? safeToSpendAccountIDs,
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
      safeToSpendAccountIDs:
          safeToSpendAccountIDs ?? this.safeToSpendAccountIDs,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DisplayPreferences &&
      other.appearance == appearance &&
      listEquals(other.overviewWidgets, overviewWidgets) &&
      other.breakdownChart == breakdownChart &&
      other.breakdownLevel == breakdownLevel &&
      other.chartColours == chartColours &&
      other.savingsPocketID == savingsPocketID &&
      other.accountBalanceIDs == accountBalanceIDs &&
      other.safeToSpendAccountIDs == safeToSpendAccountIDs;

  @override
  int get hashCode => Object.hash(
    appearance,
    Object.hashAll(overviewWidgets),
    breakdownChart,
    breakdownLevel,
    chartColours,
    savingsPocketID,
    accountBalanceIDs,
    safeToSpendAccountIDs,
  );
}

import 'package:equatable/equatable.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';

class DisplayPreferences extends Equatable {
  new({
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
    this.scanStripEnabled = true,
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
  final bool scanStripEnabled;

  DisplayPreferences copyWith({
    Appearance? appearance,
    List<OverviewWidgetKind>? overviewWidgets,
    BreakdownChart? breakdownChart,
    BreakdownLevel? breakdownLevel,
    ChartColours? chartColours,
    String? Function()? savingsPocketID,
    ChosenSourceIDs? accountBalanceIDs,
    bool? scanStripEnabled,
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
      scanStripEnabled: scanStripEnabled ?? this.scanStripEnabled,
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
    scanStripEnabled,
  ];
}

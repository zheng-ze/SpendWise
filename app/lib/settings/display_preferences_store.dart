import 'package:shared_preferences/shared_preferences.dart';

import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';

class DisplayPreferencesStore {
  new(this.prefs);

  static Future<DisplayPreferencesStore> open() async =>
      DisplayPreferencesStore(await SharedPreferences.getInstance());

  final SharedPreferences prefs;

  static const appearanceKey = 'display.v1.appearance';
  static const overviewWidgetsKey = 'display.v1.overviewWidgets';
  static const breakdownChartKey = 'display.v1.breakdownChart';
  static const breakdownLevelKey = 'display.v1.breakdownLevel';
  static const chartColoursKey = 'display.v1.chartColours';
  static const savingsPocketKey = 'display.v1.savingsPocket';
  static const accountBalancesKey = 'display.v1.accountBalances';
  static const scanStripEnabledKey = 'scanStripEnabled';
  static const retiredSafeToSpendAccountsKey = 'display.v1.safeToSpendAccounts';

  DisplayPreferences load() {
    final widgetsRaw = prefs.getString(overviewWidgetsKey);
    return DisplayPreferences(
      appearance: Appearance.fromCode(prefs.getString(appearanceKey)),
      overviewWidgets: widgetsRaw == null
          ? DisplayPreferences.defaults.overviewWidgets
          : _decodeWidgets(widgetsRaw),
      breakdownChart: BreakdownChart.fromCode(
        prefs.getString(breakdownChartKey),
      ),
      breakdownLevel: BreakdownLevel.fromCode(
        prefs.getString(breakdownLevelKey),
      ),
      chartColours: ChartColours.fromCode(prefs.getString(chartColoursKey)),
      savingsPocketID: prefs.getString(savingsPocketKey),
      accountBalanceIDs: _decodeChosenIDs(prefs.get(accountBalancesKey)),
      scanStripEnabled: _decodeScanStrip(prefs.get(scanStripEnabledKey)),
    );
  }

  Future<void> save(DisplayPreferences preferences) async {
    await prefs.setString(appearanceKey, preferences.appearance.code);
    await prefs.setString(
      overviewWidgetsKey,
      preferences.overviewWidgets.map((widget) => widget.code).join(','),
    );
    await prefs.setString(breakdownChartKey, preferences.breakdownChart.code);
    await prefs.setString(breakdownLevelKey, preferences.breakdownLevel.code);
    await prefs.setString(chartColoursKey, preferences.chartColours.code);
    final pocketID = preferences.savingsPocketID;
    if (pocketID == null) {
      await prefs.remove(savingsPocketKey);
    } else {
      await prefs.setString(savingsPocketKey, pocketID);
    }
    await _saveChosenIDs(accountBalancesKey, preferences.accountBalanceIDs);
    await prefs.setBool(scanStripEnabledKey, preferences.scanStripEnabled);
    await prefs.remove(retiredSafeToSpendAccountsKey);
  }

  Future<void> _saveChosenIDs(String key, ChosenSourceIDs chosen) async {
    if (chosen.ids.isEmpty) {
      await prefs.remove(key);
      return;
    }
    final sortedIDs = chosen.ids.toList()..sort();
    await prefs.setString(key, sortedIDs.join(','));
  }

  static bool _decodeScanStrip(Object? raw) => raw is! bool || raw;

  static ChosenSourceIDs _decodeChosenIDs(Object? raw) {
    if (raw is! String || raw.isEmpty) return ChosenSourceIDs();
    final ids = raw.split(',').where((segment) => segment.isNotEmpty).toSet();
    return ChosenSourceIDs(ids);
  }

  static List<OverviewWidgetKind> _decodeWidgets(String raw) {
    if (raw.isEmpty) return const [];
    final seen = <OverviewWidgetKind>{};
    final widgets = <OverviewWidgetKind>[];
    for (final code in raw.split(',')) {
      final widget = OverviewWidgetKind.fromCode(code);
      if (widget == null || !seen.add(widget)) continue;
      widgets.add(widget);
    }
    return widgets;
  }
}

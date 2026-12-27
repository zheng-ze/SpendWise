import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/breakdown_preferences_provider.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/boot/display_preference_bindings.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/display_preferences.dart';

ProviderContainer _boundContainer() {
  SharedPreferences.setMockInitialValues({});
  return ProviderContainer.test(overrides: displayPreferenceBindings);
}

Future<void> _replace(ProviderContainer container, DisplayPreferences next) =>
    container.read(displayPreferencesProvider.notifier).replace(next);

void main() {
  test('chart colours follow the aggregate', () async {
    final container = _boundContainer();
    final seen = <ChartColours>[];
    container.listen(chartColoursProvider, (_, next) => seen.add(next));

    await _replace(
      container,
      DisplayPreferences(chartColours: ChartColours.contrasting),
    );
    await pumpEventQueue();

    expect(seen, [ChartColours.contrasting]);
  });

  test('breakdown preferences follow the aggregate', () async {
    final container = _boundContainer();
    final seen = <BreakdownPreferences>[];
    container.listen(breakdownPreferencesProvider, (_, next) => seen.add(next));

    await _replace(
      container,
      DisplayPreferences(
        breakdownChart: BreakdownChart.categoryMap,
        breakdownLevel: BreakdownLevel.subcategories,
        chartColours: ChartColours.themeShades,
      ),
    );
    await pumpEventQueue();

    expect(seen, [
      (
        chart: BreakdownChart.categoryMap,
        level: BreakdownLevel.subcategories,
        colours: ChartColours.themeShades,
      ),
    ]);
  });

  test('the scan strip setting follows the aggregate', () async {
    final container = _boundContainer();
    final seen = <bool>[];
    container.listen(scanStripEnabledProvider, (_, next) => seen.add(next));

    await _replace(container, DisplayPreferences(scanStripEnabled: false));
    await pumpEventQueue();

    expect(seen, [false]);
  });

  test('an unrelated preference notifies no narrow provider', () async {
    final container = _boundContainer();
    var notifications = 0;
    container
      ..listen(chartColoursProvider, (_, _) => notifications++)
      ..listen(breakdownPreferencesProvider, (_, _) => notifications++)
      ..listen(scanStripEnabledProvider, (_, _) => notifications++);

    await _replace(container, DisplayPreferences(appearance: Appearance.dark));
    await pumpEventQueue();

    expect(notifications, 0);
  });
}

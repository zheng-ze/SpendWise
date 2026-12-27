import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/main.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/display_preferences.dart';

void main() {
  test('themeModeFor maps every appearance to its theme mode', () {
    expect(themeModeFor(Appearance.system), ThemeMode.system);
    expect(themeModeFor(Appearance.light), ThemeMode.light);
    expect(themeModeFor(Appearance.dark), ThemeMode.dark);
  });

  test('a failing preferences read falls back to the defaults', () async {
    final loaded = await loadInitialDisplayPreferences(
      () => throw StateError('no prefs'),
    );

    expect(loaded, DisplayPreferences.defaults);
  });

  test('a read that throws still boots with defaults', () async {
    final loaded = await loadInitialDisplayPreferences(
      () async => throw Exception('storage unavailable'),
    );

    expect(loaded, DisplayPreferences.defaults);
  });
}

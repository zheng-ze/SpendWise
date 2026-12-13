import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/main.dart';
import 'package:spendwise/settings/display_preferences.dart';

void main() {
  setUp(() {
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {};
    addTearDown(() => debugPrint = original);
  });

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
}

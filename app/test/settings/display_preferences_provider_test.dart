import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/main.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';

import '../support/recording_app_logger.dart';

final _darkCustom = DisplayPreferences(
  appearance: Appearance.dark,
  overviewWidgets: const [
    OverviewWidgetKind.comingUp,
    OverviewWidgetKind.today,
    OverviewWidgetKind.recentEntries,
    OverviewWidgetKind.topCategories,
  ],
);

const _accountIdA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _accountIdB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

ProviderContainer _containerWith(DisplayPreferences initial) {
  final container = ProviderContainer(
    overrides: [initialDisplayPreferencesProvider.overrideWithValue(initial)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('replacing preferences updates state and persists', () async {
    final container = _containerWith(DisplayPreferences.defaults);

    await container
        .read(displayPreferencesProvider.notifier)
        .replace(_darkCustom);

    expect(container.read(displayPreferencesProvider), _darkCustom);
    final prefs = await SharedPreferences.getInstance();
    expect(DisplayPreferencesStore(prefs).load(), _darkCustom);
  });

  test('a failing write keeps the new state and logs the failure', () async {
    final logger = RecordingAppLogger();
    final failure = Exception('no prefs');
    final container = ProviderContainer(
      overrides: [
        initialDisplayPreferencesProvider.overrideWithValue(
          DisplayPreferences.defaults,
        ),
        displayPreferencesStoreOpenerProvider.overrideWithValue(
          () => throw failure,
        ),
        appLoggerProvider.overrideWithValue(logger),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(displayPreferencesProvider.notifier)
        .replace(_darkCustom);

    expect(container.read(displayPreferencesProvider), _darkCustom);
    expect(logger.errors.single.message, 'Display preferences write failed');
    expect(logger.errors.single.error, same(failure));
  });

  test('a restart keeps Dark and a custom widget order', () async {
    final first = _containerWith(DisplayPreferences.defaults);
    await first.read(displayPreferencesProvider.notifier).replace(_darkCustom);
    first.dispose();

    final prefs = await SharedPreferences.getInstance();
    final restarted = _containerWith(DisplayPreferencesStore(prefs).load());

    expect(
      restarted.read(displayPreferencesProvider).appearance,
      Appearance.dark,
    );
    expect(restarted.read(displayPreferencesProvider).overviewWidgets, [
      OverviewWidgetKind.comingUp,
      OverviewWidgetKind.today,
      OverviewWidgetKind.recentEntries,
      OverviewWidgetKind.topCategories,
    ]);
  });

  test('a restart keeps the chosen account balance IDs', () async {
    final chosen = ChosenSourceIDs(const {_accountIdA, _accountIdB});
    final first = _containerWith(DisplayPreferences.defaults);
    await first
        .read(displayPreferencesProvider.notifier)
        .replace(DisplayPreferences(accountBalanceIDs: chosen));
    first.dispose();

    final prefs = await SharedPreferences.getInstance();
    final restarted = _containerWith(DisplayPreferencesStore(prefs).load());

    expect(
      restarted.read(displayPreferencesProvider).accountBalanceIDs,
      chosen,
    );
  });

  test('a read that throws still boots with defaults', () async {
    final loaded = await loadInitialDisplayPreferences(
      () async => throw Exception('storage unavailable'),
    );

    expect(loaded, DisplayPreferences.defaults);
  });
}

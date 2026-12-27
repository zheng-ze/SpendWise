import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';
import 'package:spendwise/ui/shell/boot_chrome.dart';
import 'package:spendwise/ui/shell/shell_app_content.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

Future<void> main() async {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/instrument_sans/OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const ['InstrumentSans'], license);
  });
  WidgetsFlutterBinding.ensureInitialized();
  final initial = await loadInitialDisplayPreferences();
  runApp(
    ProviderScope(
      overrides: [
        initialDisplayPreferencesProvider.overrideWithValue(initial),
        ...appBindings(),
      ],
      child: const SpendWiseApp(),
    ),
  );
}

@visibleForTesting
Future<DisplayPreferences> loadInitialDisplayPreferences([
  Future<DisplayPreferencesStore> Function()? open,
]) async {
  try {
    final store = await (open ?? DisplayPreferencesStore.open)();
    return store.load();
  } on Object catch (error, stackTrace) {
    defaultAppLogger.error(
      'Display preferences preload failed',
      error: error,
      stackTrace: stackTrace,
    );
    return DisplayPreferences.defaults;
  }
}

ThemeMode themeModeFor(Appearance appearance) => switch (appearance) {
  Appearance.system => ThemeMode.system,
  Appearance.light => ThemeMode.light,
  Appearance.dark => ThemeMode.dark,
};

class SpendWiseApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(
      displayPreferencesProvider.select(
        (preferences) => preferences.appearance,
      ),
    );
    return MaterialApp(
      title: 'SpendWise',
      theme: buildSpendWiseTheme(Brightness.light),
      darkTheme: buildSpendWiseTheme(Brightness.dark),
      themeMode: themeModeFor(appearance),
      builder: buildShellAppContent,
      home: const BootChrome(),
    );
  }
}

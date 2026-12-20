import 'package:spendwise/settings/display_preferences_store.dart';

class AppSettings {
  const AppSettings();

  Future<bool> scanStripEnabled() async {
    final store = await DisplayPreferencesStore.open();
    return store.scanStripEnabled();
  }

  Future<void> setScanStripEnabled({required bool value}) async {
    final store = await DisplayPreferencesStore.open();
    await store.setScanStripEnabled(value: value);
  }
}

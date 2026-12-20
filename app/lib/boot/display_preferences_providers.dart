import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';

final initialDisplayPreferencesProvider = Provider<DisplayPreferences>(
  (ref) => DisplayPreferences.defaults,
);

final displayPreferencesStoreOpenerProvider =
    Provider<Future<DisplayPreferencesStore> Function()>(
      (ref) => DisplayPreferencesStore.open,
    );

final displayPreferencesProvider =
    NotifierProvider<DisplayPreferencesNotifier, DisplayPreferences>(
      DisplayPreferencesNotifier.new,
    );

class DisplayPreferencesNotifier extends Notifier<DisplayPreferences> {
  @override
  DisplayPreferences build() => ref.watch(initialDisplayPreferencesProvider);

  Future<void> replace(DisplayPreferences next) async {
    state = next;
    try {
      final store = await ref.read(displayPreferencesStoreOpenerProvider)();
      await store.save(next);
    } on Exception catch (error, stackTrace) {
      ref
          .read(appLoggerProvider)
          .error(
            'Display preferences write failed',
            error: error,
            stackTrace: stackTrace,
          );
    }
  }
}

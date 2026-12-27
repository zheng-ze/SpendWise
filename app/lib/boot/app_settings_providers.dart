import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/settings/app_settings.dart';

final appSettingsProvider = Provider<AppSettings>((ref) => const AppSettings());

Override get scanStripBinding => scanStripEnabledProvider.overrideWith(
  (ref) => ref.watch(appSettingsProvider).scanStripEnabled(),
);

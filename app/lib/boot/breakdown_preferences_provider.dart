import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';

final breakdownPreferencesProvider = Provider<BreakdownPreferences>(
  (ref) => throw const ProviderNotBound('breakdownPreferencesProvider'),
);

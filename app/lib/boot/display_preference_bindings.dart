import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/breakdown_preferences_provider.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';

List<Override> get displayPreferenceBindings => [
  chartColoursProvider.overrideWith(
    (ref) => ref.watch(
      displayPreferencesProvider.select((value) => value.chartColours),
    ),
  ),
  breakdownPreferencesProvider.overrideWith(
    (ref) => ref.watch(
      displayPreferencesProvider.select(
        (value) => (
          chart: value.breakdownChart,
          level: value.breakdownLevel,
          colours: value.chartColours,
        ),
      ),
    ),
  ),
];

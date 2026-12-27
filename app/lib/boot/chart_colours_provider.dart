import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';
import 'package:spendwise/settings/chart_colours.dart';

final chartColoursProvider = Provider<ChartColours>(
  (ref) => throw const ProviderNotBound('chartColoursProvider'),
);

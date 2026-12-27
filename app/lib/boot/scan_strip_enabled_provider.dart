import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

final scanStripEnabledProvider = FutureProvider<bool>(
  (ref) => throw const ProviderNotBound('scanStripEnabledProvider'),
);

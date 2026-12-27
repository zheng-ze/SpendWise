import 'dart:ui' show AppLifecycleState;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

abstract interface class BootControls {
  Future<void> retry();

  void handleLifecycle(AppLifecycleState state);
}

final bootControlsProvider = Provider<BootControls>(
  (ref) => throw const ProviderNotBound('bootControlsProvider'),
);

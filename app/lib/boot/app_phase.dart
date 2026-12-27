import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

sealed class AppPhase {
  const new();
}

class Loading extends AppPhase {
  const new();
}

class Ready extends AppPhase {
  const new();
}

class Failed extends AppPhase {
  const new(this.error, [this.stackTrace]);

  final Object error;

  final StackTrace? stackTrace;
}

final appPhaseProvider = Provider<AppPhase>(
  (ref) => throw const ProviderNotBound('appPhaseProvider'),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/providers.dart';

Future<Ready> readyPhase(ProviderContainer container) async {
  while (container.read(appBootProvider) is! Ready) {
    await Future<void>.delayed(Duration.zero);
  }
  return container.read(appBootProvider) as Ready;
}

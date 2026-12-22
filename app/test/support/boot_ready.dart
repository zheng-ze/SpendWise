import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/providers.dart';

Future<T> awaitPhase<T extends AppPhase>(
  ProviderContainer container, {
  Duration? timeout,
}) async {
  Future<T> wait() async {
    while (container.read(appBootProvider) is! T) {
      await pumpEventQueue(times: 1);
    }
    return container.read(appBootProvider) as T;
  }

  if (timeout == null) return wait();
  return wait().timeout(timeout);
}

Future<Ready> readyPhase(ProviderContainer container, {Duration? timeout}) =>
    awaitPhase<Ready>(container, timeout: timeout);

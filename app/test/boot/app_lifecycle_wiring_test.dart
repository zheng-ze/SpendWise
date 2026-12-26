import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/ui/shell/app_lifecycle_observer.dart';

import '../support/boot_ready.dart';
import '../support/recording_ledger_store.dart';
import '../support/ui_test_timeout.dart';

void main() {
  testWidgets(
    'a real platform lifecycle notification reaches the registered AppBoot',
    (tester) async {
      final store = RecordingLedgerStore(hasSeeded: true);
      final container = ProviderContainer(
        overrides: [
          storeProvider.overrideWithValue(store),
          databaseConnectionProvider.overrideWith(
            (ref) async => NativeDatabase.memory(),
          ),
          ...appBindings(),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AppLifecycleObserver(child: SizedBox.shrink()),
        ),
      );
      await tester.runAsync(() => awaitPhase<Ready>(container));
      store.calls.clear();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(store.calls, contains(StoreCall.flushNow));
    },
    timeout: uiTestTimeout,
  );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/shell/boot_chrome.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../support/ui_test_timeout.dart';

class _FakeControls implements BootControls {
  int retries = 0;

  @override
  Future<void> retry() async => retries++;

  @override
  void handleLifecycle(AppLifecycleState state) {}
}

Future<_FakeControls> _pumpChrome(WidgetTester tester, AppPhase phase) async {
  final controls = _FakeControls();
  final scope = ProviderScope(
    overrides: [
      appPhaseProvider.overrideWithValue(phase),
      bootControlsProvider.overrideWithValue(controls),
    ],
    child: MaterialApp(
      theme: buildSpendWiseTheme(Brightness.light),
      home: const BootChrome(),
    ),
  );
  await tester.pumpWidget(scope);
  return controls;
}

void main() {
  testWidgets('a failed boot offers a retry that asks the boot to retry', (
    tester,
  ) async {
    final controls = await _pumpChrome(tester, const Failed('offline'));

    await tester.tap(find.text(loadErrorRetryLabel));
    await tester.pump();

    expect(controls.retries, 1);
  }, timeout: uiTestTimeout);

  testWidgets('a loading boot shows the loading state and no retry', (
    tester,
  ) async {
    await _pumpChrome(tester, const Loading());

    expect(find.bySemanticsLabel('Loading your data'), findsOneWidget);
    expect(find.text(loadErrorRetryLabel), findsNothing);
  }, timeout: uiTestTimeout);
}

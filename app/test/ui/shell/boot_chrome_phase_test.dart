import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/shell/boot_chrome.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../support/ui_test_timeout.dart';

class _PhaseBoot extends AppBootNotifier {
  _PhaseBoot(this.phase);

  final AppPhase phase;
  int retries = 0;

  @override
  AppPhase build() => phase;

  @override
  Future<void> retry() async => retries++;
}

Future<void> _pumpChrome(WidgetTester tester, _PhaseBoot boot) async {
  final scope = ProviderScope(
    overrides: [appBootProvider.overrideWith(() => boot)],
    child: MaterialApp(
      theme: buildSpendWiseTheme(Brightness.light),
      home: const BootChrome(),
    ),
  );
  await tester.pumpWidget(scope);
}

void main() {
  testWidgets('a failed boot offers a retry that asks the boot to retry', (
    tester,
  ) async {
    final boot = _PhaseBoot(const Failed('offline'));
    await _pumpChrome(tester, boot);

    await tester.tap(find.text(loadErrorRetryLabel));
    await tester.pump();

    expect(boot.retries, 1);
  }, timeout: uiTestTimeout);

  testWidgets('a loading boot shows the loading state and no retry', (
    tester,
  ) async {
    final boot = _PhaseBoot(const Loading());
    await _pumpChrome(tester, boot);

    expect(find.bySemanticsLabel('Loading your data'), findsOneWidget);
    expect(find.text(loadErrorRetryLabel), findsNothing);
  }, timeout: uiTestTimeout);
}

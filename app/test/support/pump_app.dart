import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/window_binding.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import 'ledger_overrides.dart';
import 'phone_shell.dart';
import 'scan_strip_override.dart';

enum ParitySize {
  phone(Size(320, 760)),
  compact(Size(320, 560)),
  desktop(Size(1440, 900)),
  desktopNarrow(Size(900, 700));

  new(this.size);

  final Size size;
}

String paritySizeLabel(ParitySize size) => switch (size) {
  ParitySize.phone => 'phone',
  ParitySize.compact => 'compact',
  ParitySize.desktop => 'desktop',
  ParitySize.desktopNarrow => 'desktopNarrow',
};

const _devicePixelRatio = 1.0;
const phoneWindow = Size(390, 844);

Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  Ledger? ledger,
  Override? ledgerOverride,
  AnalysisReadsNotifier Function() analysis = AnalysisQueriesNotifier.new,
  DateTime? today,
  ParitySize size = ParitySize.phone,
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  assert(
    ledger == null || ledgerOverride == null,
    'Pass ledger or ledgerOverride, not both.',
  );
  tester.view.devicePixelRatio = _devicePixelRatio;
  tester.view.physicalSize = size.size;
  addTearDown(tester.view.reset);

  final source = ledgerOverride ?? ledgerProvider.overrideWithValue(ledger);
  final container = ProviderContainer(
    overrides: [
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      ...ledgerOverridesFrom(source),
      ...analysisBindings(notifier: analysis),
      scanStripShownOverride,
      if (today != null) clockProvider.overrideWithValue(() => today),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);

  final app = MaterialApp(
    theme: buildSpendWiseTheme(brightness),
    home: phoneShell(child),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: app),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void useWindow(
  WidgetTester tester,
  Size size, {
  FakeViewPadding padding = FakeViewPadding.zero,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = _devicePixelRatio;
  tester.view.padding = padding;
  addTearDown(tester.view.reset);
}

Future<void> pumpWindowApp(
  WidgetTester tester,
  ProviderContainer container, {
  required Widget home,
  Brightness? brightness,
}) async {
  final app = MaterialApp(
    theme: brightness == null ? null : buildSpendWiseTheme(brightness),
    builder: (_, child) => WindowBinding(child: child),
    home: WindowShell(child: home),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: app),
  );
  await tester.pumpAndSettle();
}

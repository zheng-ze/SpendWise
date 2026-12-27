import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

import 'ledger_overrides.dart';
import 'scan_strip_override.dart';

final layoutModeFixture = StateProvider<LayoutMode>((ref) => LayoutMode.phone);

final ledgerFixture = StateProvider<Ledger?>((ref) => null);

final Override layoutModeFixtureOverride = layoutModeProvider.overrideWith(
  (ref) => ref.watch(layoutModeFixture),
);

ProviderContainer buildPaneContainer({
  required Ledger ledger,
  required List<Override> overrides,
}) {
  final ledgerSource = ledgerProvider.overrideWith(
    (ref) => ref.watch(ledgerFixture),
  );
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverridesFrom(ledgerSource),
      ...analysisBindings(),
      layoutModeFixtureOverride,
      scanStripShownOverride,
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  container.read(ledgerFixture.notifier).state = ledger;
  return container;
}

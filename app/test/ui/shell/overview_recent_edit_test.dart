import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/pump_app.dart';
import '../../support/select_destination.dart';
import '../../support/ui_test_timeout.dart';
import '../overview/overview_fixture.dart';
import 'boot_chrome_host.dart';

const _entryName = 'Coffee run';
const _otherEntryName = 'Bus fare';
const _phoneWindow = Size(390, 844);

void main() {
  testWidgets(
    'tapping a Recent entries row opens Edit entry and Overview stays selected',
    (tester) async {
      final container = await _pumpNoCapOverview(tester);

      await tester.tap(find.text(_entryName));
      await tester.pumpAndSettle();

      _expectEditSheetFor(_entryName, _otherEntryName);
      expect(
        container.read(selectedDestinationProvider),
        ShellDestination.overview,
      );
    },
    timeout: uiTestTimeout,
  );

  testWidgets('tapping a Needs attention row opens Edit entry for that entry', (
    tester,
  ) async {
    await _pumpNoCapOverview(tester, categoryID: null);

    await tester.tap(find.textContaining(overviewAttentionChooseCategory));
    await tester.pumpAndSettle();

    _expectEditSheetFor(_entryName, _otherEntryName);
  }, timeout: uiTestTimeout);

  testWidgets(
    'tapping Set a monthly cap with Edit entry open only dismisses the sheet',
    (tester) async {
      final container = await _pumpNoCapOverview(tester);
      await tester.tap(find.text(_entryName));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Set a monthly cap'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(AppSheet), findsNothing);
      expect(
        container.read(selectedDestinationProvider),
        ShellDestination.overview,
      );
    },
    timeout: uiTestTimeout,
  );
}

Future<ProviderContainer> _pumpNoCapOverview(
  WidgetTester tester, {
  String? categoryID = groceriesID,
}) async {
  final state = emptyState()
    ..addEntry(
      entry(1, '-5.00', fixtureToday, name: _entryName, categoryID: categoryID),
    )
    ..addEntry(
      entry(
        2,
        '-7.00',
        DateTime.utc(2026, 10, 2),
        name: _otherEntryName,
        categoryID: groceriesID,
      ),
    );
  final ledger = Ledger(state: state);
  final container = overviewContainer(
    ledger,
    overrides: [appPhaseProvider.overrideWithValue(const Ready())],
  );
  selectDestination(container, ShellDestination.overview);
  useWindow(tester, _phoneWindow);
  await pumpBootChrome(tester, container);
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();
  return container;
}

void _expectEditSheetFor(String name, String otherName) {
  final sheet = find.byType(AppSheet);
  expect(sheet, findsOneWidget);
  expect(find.text('Edit entry'), findsWidgets);
  expect(find.descendant(of: sheet, matching: find.text(name)), findsWidgets);
  expect(
    find.descendant(of: sheet, matching: find.text(otherName)),
    findsNothing,
  );
}

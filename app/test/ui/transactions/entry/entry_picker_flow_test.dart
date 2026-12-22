import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/transactions/document_crop/document_crop_screen.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart'
    show EntryFormKind;
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

import '../../../support/row_tap.dart';
import '../../../support/ui_test_timeout.dart';
import 'new_entry_session_harness.dart';

const _cropFrame = Duration(seconds: 1);
const cropAttempts = 2000;

final _oldDate = DateTime.utc(2000, 1, 15);

Finder _entryRow(String key) => find.byKey(ValueKey('new-entry-$key'));

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(AppPickerSheet), matching: find.text(text));

Future<EntryHarness> _openAdd(
  WidgetTester tester, {
  bool scanEnabled = false,
}) async {
  final harness = await pumpShell(tester, scanEnabled: scanEnabled);
  await openAdd(tester, harness);
  return harness;
}

Future<void> _choose(WidgetTester tester, String row, String option) async {
  await tapRow(tester, _entryRow(row), scrollIntoView: true);
  await tester.tap(_inSheet(option));
  await tester.pumpAndSettle();
}

Future<void> _pickTodayAndDone(WidgetTester tester) async {
  await tester.tap(find.byKey(pickerTodayKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(pickerDoneKey));
  await tester.pumpAndSettle();
}

DateTime _today(EntryHarness harness) =>
    startOfDayUtc(harness.container.read(todayProvider));

Future<void> _makeRecurring(WidgetTester tester) =>
    _choose(tester, 'repeat', 'Every month');

Future<void> _pumpEngineUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < cropAttempts && !done(); i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(_cropFrame);
  }
  expect(done(), isTrue, reason: 'the engine did not finish');
}

void main() {
  testWidgets('the Account row sets the source account', (tester) async {
    final harness = await _openAdd(tester);

    await _choose(tester, 'account', 'Checking');

    expect(harness.draft['source'], checkingId);
  }, timeout: uiTestTimeout);

  testWidgets('the Category row sets the category', (tester) async {
    final harness = await _openAdd(tester);

    await _choose(tester, 'category', 'Coffee');

    expect(harness.draft['category'], coffeeId);
  }, timeout: uiTestTimeout);

  testWidgets('a transfer sets From and To from their pickers', (tester) async {
    final harness = await _openAdd(tester);
    harness.form.setKind(EntryFormKind.transfer);
    await tester.pumpAndSettle();

    await _choose(tester, 'from', 'Checking');
    await _choose(tester, 'to', 'Checking');

    expect(harness.draft['source'], checkingId);
    expect(harness.draft['destination'], checkingId);
  }, timeout: uiTestTimeout);

  testWidgets('the Repeat row sets the recurrence', (tester) async {
    final harness = await _openAdd(tester);

    await _makeRecurring(tester);

    expect(harness.draft['recurrence'], RecurrenceFrequency.monthly);
  }, timeout: uiTestTimeout);

  testWidgets('the Date row applies the chosen day', (tester) async {
    final harness = await _openAdd(tester);
    harness.form.applyPickedDate(_oldDate);
    await tester.pumpAndSettle();

    await tapRow(tester, _entryRow('date'), scrollIntoView: true);
    await _pickTodayAndDone(tester);

    expect(harness.draft['date'], _today(harness));
  }, timeout: uiTestTimeout);

  testWidgets('Ends then Choose date applies the end date', (tester) async {
    final harness = await _openAdd(tester);
    await _makeRecurring(tester);

    await _choose(tester, 'ends', 'Choose date');
    await _pickTodayAndDone(tester);

    expect(harness.draft['endDate'], _today(harness));
  }, timeout: uiTestTimeout);

  testWidgets('Ends then Never clears the end date choice', (tester) async {
    final harness = await _openAdd(tester);
    await _makeRecurring(tester);
    await _choose(tester, 'ends', 'Choose date');
    await _pickTodayAndDone(tester);

    await _choose(tester, 'ends', 'Never');

    final state = harness.container
        .read(entryFormViewModelProvider(null))
        .requireValue;
    expect(state.hasEndDate, isFalse);
  }, timeout: uiTestTimeout);

  testWidgets('Ends is ignored without a recurrence', (tester) async {
    final harness = await _openAdd(tester);

    harness.form.requestPickEnds();
    await tester.pumpAndSettle();

    expect(find.byType(AppPickerSheet), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('the receipt row starts a camera scan', (tester) async {
    final harness = await _openAdd(tester, scanEnabled: true);
    harness.faults.swallowScans = true;

    await _choose(tester, 'receipt', 'Scan receipt');

    expect(harness.faults.scans, [ReceiptScanSource.camera]);
  }, timeout: uiTestTimeout);

  testWidgets('the receipt row starts a gallery scan', (tester) async {
    final harness = await _openAdd(tester, scanEnabled: true);
    harness.faults.swallowScans = true;

    await _choose(tester, 'receipt', 'Choose photo');

    expect(harness.faults.scans, [ReceiptScanSource.gallery]);
  }, timeout: uiTestTimeout);

  testWidgets('a confirmed document crop is applied to the form', (
    tester,
  ) async {
    final harness = await _openAdd(tester);
    final bytes = (await tester.runAsync(solidPng))!;

    harness.form.requestDocumentCrop(bytes);
    await tester.pump(_cropFrame);
    final confirm = find.descendant(
      of: find.byType(DocumentCropScreen),
      matching: find.widgetWithIcon(IconButton, Icons.check),
    );
    await _pumpEngineUntil(
      tester,
      () => tester.widget<IconButton>(confirm).onPressed != null,
    );
    await tester.tap(confirm);
    final screen = find.byType(DocumentCropScreen);
    await _pumpEngineUntil(tester, () => screen.evaluate().isEmpty);

    expect(find.byType(DocumentCropScreen), findsNothing);
    expect(harness.faults.crops, hasLength(1));
  }, timeout: uiTestTimeout);

  testWidgets('leaving the document crop applies nothing', (tester) async {
    final harness = await _openAdd(tester);
    final bytes = (await tester.runAsync(solidPng))!;

    harness.form.requestDocumentCrop(bytes);
    await tester.pump(_cropFrame);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    navigator.pop();
    await tester.pumpAndSettle();

    expect(find.byType(DocumentCropScreen), findsNothing);
    expect(harness.faults.crops, isEmpty);
  }, timeout: uiTestTimeout);
}

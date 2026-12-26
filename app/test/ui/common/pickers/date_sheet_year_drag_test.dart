import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/date_picker_sheet.dart';
import 'package:test_support/test_support.dart';

import '../../../support/picker_sheet_harness.dart';
import '../../../support/ui_test_timeout.dart';

const _yearToggleLabel = 'March 2000';

Future<PickerOpener<DateTime>> _openDateSheet(
  WidgetTester tester, {
  DateTime Function()? clock,
}) async {
  final opener = await openPicker<DateTime>(
    tester,
    size: phoneTallSize,
    overrides: [
      clockProvider.overrideWithValue(clock ?? () => DateTime.utc(2000, 3, 10)),
    ],
    open: (context) => showDatePickerSheet(
      context: context,
      presentation: presentationFor(phoneTallSize),
      title: 'Date',
      initialDate: localDateTime(2000, 3, 10),
      firstDate: DateTime.utc(2000),
      lastDate: DateTime.utc(2100),
    ),
  );
  await tester.tap(find.text(_yearToggleLabel));
  await tester.pumpAndSettle();
  return opener;
}

void main() {
  testWidgets('dragging from the year grid dismisses the date sheet', (
    tester,
  ) async {
    final opener = await _openDateSheet(tester);
    await tester.drag(find.byType(YearPicker), const Offset(0, 700));
    await tester.pumpAndSettle();

    expect(opener.completed, isTrue);
    expect(find.byType(DatePickerSheet), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('Today picks the current day even after midnight passed', (
    tester,
  ) async {
    var now = DateTime.utc(2000, 3, 10);
    final opener = await _openDateSheet(tester, clock: () => now);
    now = DateTime.utc(2000, 3, 12);
    ProviderScope.containerOf(tester.element(find.byType(DatePickerSheet)))
        .invalidate(todayProvider);
    await tester.pump();

    await tester.tap(find.byKey(pickerTodayKey));
    await tester.tap(find.byKey(pickerDoneKey));
    await tester.pumpAndSettle();

    expect(opener.result, localDateTime(2000, 3, 12));
  }, timeout: uiTestTimeout);
}

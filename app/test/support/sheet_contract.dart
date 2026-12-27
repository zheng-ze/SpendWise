import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/sheet_alert.dart';

void useSheetSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

double appSheetHeight(WidgetTester tester, [int index = 0]) =>
    tester.getSize(find.byType(AppSheet).at(index)).height;

void expectSheetCapped(WidgetTester tester, Size size, [int index = 0]) {
  expect(
    appSheetHeight(tester, index),
    lessThanOrEqualTo(0.66 * size.height + 1),
  );
}

void expectAllSheetsCapped(WidgetTester tester, Size size) {
  final count = find.byType(AppSheet).evaluate().length;
  expect(count, greaterThan(0));
  for (var i = 0; i < count; i++) {
    expectSheetCapped(tester, size, i);
  }
}

void expectAlertOutsideSheet(WidgetTester tester) {
  final banner = find.byType(SheetAlert);
  final insideSheet = find.ancestor(
    of: banner,
    matching: find.byType(AppSheet),
  );
  expect(banner, findsOneWidget);
  expect(insideSheet, findsNothing);
}

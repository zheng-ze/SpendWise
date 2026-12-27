import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_presentation.dart';

const sheetCompletionTimeout = Duration(seconds: 5);

const ValueKey<String> sheetDraftKey = ValueKey('sheet-draft');

Widget _defaultSheetBuilder(BuildContext context) => const AppSheet(
  header: Text('Draft'),
  body: TextField(key: sheetDraftKey),
);

AppSheetRoute<void> pushTestSheet(
  BuildContext context, {
  WidgetBuilder builder = _defaultSheetBuilder,
}) {
  final route = AppSheetRoute<void>(
    presentation: sheetPresentationOf(context),
    presentationResolver: sheetPresentationOf,
    builder: builder,
  );
  Navigator.of(context, rootNavigator: true).push(route);
  return route;
}

Future<void> closeTestSheet(
  WidgetTester tester,
  AppSheetRoute<dynamic> route,
) async {
  route.navigator!.pop();
  await tester.pumpAndSettle();
  await route.completed.timeout(sheetCompletionTimeout);
}

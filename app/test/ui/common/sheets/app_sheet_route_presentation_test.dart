import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';

import '../../../support/ui_test_timeout.dart';

const _sheet = AppSheet(header: Text('sheet'), body: Text('body'));

Widget _sheetBody(BuildContext context) => _sheet;

class _Harness {
  final navigator = GlobalKey<NavigatorState>();

  AppSheetRoute<void> push() {
    final route = AppSheetRoute<void>(builder: _sheetBody);
    navigator.currentState!.push(route);
    return route;
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  ValueNotifier<LayoutMode>? mode,
}) async {
  final harness = _Harness();
  Widget scoped(BuildContext context, Widget? child) {
    final content = child ?? const SizedBox.shrink();
    if (mode == null) return content;
    return ValueListenableBuilder<LayoutMode>(
      valueListenable: mode,
      builder: (_, value, _) => LayoutModeScope(mode: value, child: content),
    );
  }

  final app = MaterialApp(
    navigatorKey: harness.navigator,
    builder: scoped,
    home: const Scaffold(body: Text('home')),
  );
  await tester.pumpWidget(app);
  return harness;
}

AppSheetPresentation _shownPresentation(WidgetTester tester) {
  final sheet = tester.element(find.byWidget(_sheet));
  return AppSheetAlertSlot.maybeOf(sheet)!.presentation;
}

void main() {
  testWidgets('takes the scope mode before the first frame', (tester) async {
    final mode = ValueNotifier(LayoutMode.open);
    addTearDown(mode.dispose);
    final harness = await _pump(tester, mode: mode);

    final route = harness.push();

    expect(route.dimsBackground, isFalse);
    await tester.pumpAndSettle();
    expect(_shownPresentation(tester), AppSheetPresentation.open);
  }, timeout: uiTestTimeout);

  testWidgets('follows a live mode change', (tester) async {
    final mode = ValueNotifier(LayoutMode.phone);
    addTearDown(mode.dispose);
    final harness = await _pump(tester, mode: mode);
    final route = harness.push();
    await tester.pumpAndSettle();
    expect(route.dimsBackground, isTrue);

    mode.value = LayoutMode.desktop;
    await tester.pumpAndSettle();

    expect(route.dimsBackground, isFalse);
    expect(_shownPresentation(tester), AppSheetPresentation.desktop);
  }, timeout: uiTestTimeout);

  testWidgets('falls back to phone without a scope', (tester) async {
    final harness = await _pump(tester);

    final route = harness.push();

    expect(route.dimsBackground, isTrue);
    await tester.pumpAndSettle();
    expect(_shownPresentation(tester), AppSheetPresentation.phone);
  }, timeout: uiTestTimeout);

  test('dims the background before it is installed', () {
    final route = AppSheetRoute<void>(builder: _sheetBody);

    expect(route.dimsBackground, isTrue);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';

import '../../../support/layout_scope_builder.dart';
import '../../../support/sheet_contract.dart';
import '../../../support/sheet_routes.dart';
import '../../../support/ui_test_timeout.dart';

const _windowSize = Size(402, 874);
const _insets = {
  'taller than the window': 2653.0,
  'below zero while the keyboard bounces': -3.0,
};

const _sheet = AppSheet(header: Text('sheet'), body: Text('body'));

void main() {
  final cases = [
    for (final mode in LayoutMode.values)
      for (final MapEntry(key: name, value: inset) in _insets.entries)
        (mode: mode, name: name, inset: inset),
  ];
  for (final (:mode, :name, :inset) in cases) {
    testWidgets('${mode.name}: a sheet survives a keyboard inset $name', (
      tester,
    ) async {
      useSheetSize(tester, _windowSize);
      addTearDown(tester.view.resetViewInsets);
      final app = MaterialApp(
        builder: layoutScopeBuilder(mode),
        home: const Scaffold(body: Text('home')),
      );
      await tester.pumpWidget(app);
      pushTestSheet(tester.element(find.text('home')), builder: (_) => _sheet);
      await tester.pumpAndSettle();

      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('body').hitTestable(), findsOneWidget);
    }, timeout: uiTestTimeout);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_step.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_step_handlers.dart';

import '../../../support/layout_scope_builder.dart';
import '../../../support/ledger_overrides.dart';
import '../../../support/picker_sheet_harness.dart';
import '../../../support/sheet_contract.dart';
import '../../../support/ui_test_timeout.dart';

const _openLabel = 'open category';

Future<List<ModalRoute<dynamic>>> _openCategoryPicker(
  WidgetTester tester,
) async {
  useSheetSize(tester, phoneTallSize);
  final routes = <ModalRoute<dynamic>>[];
  final launcher = Consumer(
    builder: (context, ref, _) => TextButton(
      onPressed: () => dispatchEntryFormStep(
        context,
        ref,
        null,
        PickCategoryRequested(),
        onPickerRouteCreated: routes.add,
      ),
      child: const Text(_openLabel),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: ledgerOverrides(Ledger()),
      child: MaterialApp(
        builder: layoutScopeBuilder(LayoutMode.phone),
        home: Scaffold(body: launcher),
      ),
    ),
  );
  await tester.tap(find.text(_openLabel));
  await tester.pumpAndSettle();
  return routes;
}

void main() {
  testWidgets('reports the created picker route once', (tester) async {
    final routes = await _openCategoryPicker(tester);

    expect(find.byType(AppPickerSheet), findsOneWidget);
    expect(routes, hasLength(1));
    expect(routes.single, isA<AppSheetRoute<dynamic>>());
  }, timeout: uiTestTimeout);
}

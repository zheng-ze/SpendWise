import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/settings/category/category_list_screen.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_screen.dart';
import 'package:spendwise/ui/settings/settings_flow.dart';
import 'package:spendwise/ui/settings/settings_root_view_model.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../support/ledger_overrides.dart';
import '../../support/phone_shell.dart';
import '../../support/scan_strip_override.dart';
import '../../support/ui_test_timeout.dart';

const _viewSize = Size(320, 760);
const _devicePixelRatio = 1.0;

Future<ProviderContainer> _pumpFlow(WidgetTester tester) async {
  tester.view.devicePixelRatio = _devicePixelRatio;
  tester.view.physicalSize = _viewSize;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [...ledgerOverrides(Ledger()), scanStripShownOverride],
  );
  addTearDown(container.dispose);
  final app = MaterialApp(
    theme: buildSpendWiseTheme(Brightness.light),
    home: phoneShell(const SettingsFlow()),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: app),
  );
  await tester.pumpAndSettle();
  return container;
}

NavigatorState _flowNavigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).last);

void main() {
  group('SettingsFlow navigation', () {
    testWidgets('the categories request opens the category list and back '
        'returns to settings', (tester) async {
      final container = await _pumpFlow(tester);

      container
          .read(settingsRootViewModelProvider.notifier)
          .requestCategories();
      await tester.pumpAndSettle();
      expect(find.byType(CategoryListScreen), findsOneWidget);

      _flowNavigator(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(CategoryListScreen), findsNothing);
    }, timeout: uiTestTimeout);

    testWidgets('the recycle bin request opens the recycle bin and back '
        'returns to settings', (tester) async {
      final container = await _pumpFlow(tester);

      container
          .read(settingsRootViewModelProvider.notifier)
          .requestRecycleBin();
      await tester.pumpAndSettle();
      expect(find.byType(RecycleBinScreen), findsOneWidget);

      _flowNavigator(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(RecycleBinScreen), findsNothing);
    }, timeout: uiTestTimeout);
  });
}

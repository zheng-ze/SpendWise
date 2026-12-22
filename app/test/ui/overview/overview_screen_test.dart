import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/overview/overview_screen.dart';
import 'package:spendwise/ui/overview/overview_steps.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../support/step_recorder.dart';
import '../../support/ui_test_timeout.dart';
import 'overview_fixture.dart';

const _phoneSize = Size(320, 760);
const _testDevicePixelRatio = 1.0;

Future<ProviderContainer> _pumpBareOverviewScreen(
  WidgetTester tester,
  LedgerState state,
) async {
  tester.view.physicalSize = _phoneSize;
  tester.view.devicePixelRatio = _testDevicePixelRatio;
  addTearDown(tester.view.reset);
  final ledger = Ledger(state: state);
  final container = overviewContainer(ledger);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildSpendWiseTheme(Brightness.light),
        home: const OverviewScreen(),
      ),
    ),
  );
  await tester.runAsync(() => settleAnalysis(container, ledger));
  await tester.pumpAndSettle();
  return container;
}

StepRecorder<OverviewStep> _recordSteps(ProviderContainer container) =>
    StepRecorder(container.read(overviewViewModelProvider.notifier));

void main() {
  testWidgets('Set a monthly cap requests the Budgets section', (tester) async {
    final state = emptyState()
      ..addEntry(
        entry(1, '-5.00', fixtureToday, name: 'Lunch', categoryID: groceriesID),
      );
    final container = await _pumpBareOverviewScreen(tester, state);
    final steps = _recordSteps(container);

    final action = find.text('Set a monthly cap');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pump();

    expect(steps.single, isA<OverviewBudgetsRequested>());
  }, timeout: uiTestTimeout);

  testWidgets('View History requests the history page', (tester) async {
    final container = await _pumpBareOverviewScreen(tester, defaultState());
    final steps = _recordSteps(container);

    final action = find.widgetWithText(TextButton, 'View History');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pump();

    expect(steps.single, isA<OverviewHistoryRequested>());
  }, timeout: uiTestTimeout);
}

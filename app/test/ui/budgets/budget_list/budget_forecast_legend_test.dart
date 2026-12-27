import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_forecast_legend.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../../support/ui_test_timeout.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: buildSpendWiseTheme(Brightness.light),
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('the legend names only the lines that are shown', (tester) async {
    await _pump(
      tester,
      const BudgetForecastLegend(showsForecast: true, showsLimit: false),
    );

    expect(find.text('Fill: spent'), findsOneWidget);
    expect(find.text('Line: month-end forecast'), findsOneWidget);
    expect(find.text('Line: budget limit'), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('the legend names the limit line', (tester) async {
    await _pump(
      tester,
      const BudgetForecastLegend(showsForecast: false, showsLimit: true),
    );

    expect(find.text('Line: month-end forecast'), findsNothing);
    expect(find.text('Line: budget limit'), findsOneWidget);
  }, timeout: uiTestTimeout);
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_forecast_legend.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_forecast_track.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

import '../../../support/ui_test_timeout.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: buildSpendWiseTheme(Brightness.light),
    home: Scaffold(body: child),
  ),
);

BudgetForecastTrack _track({double? forecastLine, double? limitLine}) =>
    BudgetForecastTrack(
      marks: (fill: 0.5, forecastLine: forecastLine, limitLine: limitLine),
      fillColor: Colors.blue,
      backgroundColor: Colors.grey,
      height: 7,
      radius: 4,
    );

Finder get _overlays => find.byType(OverflowBox);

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

  testWidgets('a track with no marks draws only the bar', (tester) async {
    await _pump(tester, _track());

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(_overlays, findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('a track draws one overlay per mark', (tester) async {
    await _pump(tester, _track(forecastLine: 0.8, limitLine: 0.9));

    expect(_overlays, findsNWidgets(2));
  }, timeout: uiTestTimeout);

  testWidgets('the forecast chip shows its text', (tester) async {
    await _pump(tester, const BudgetForecastChip(text: 'Over', over: true));

    expect(find.text('Over'), findsOneWidget);
  }, timeout: uiTestTimeout);
}

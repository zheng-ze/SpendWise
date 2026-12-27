import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/overview/overview_edit_sheet.dart';
import 'package:spendwise/ui/overview/overview_screen.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

const _pastRow = Offset(0, 20);

class OverviewRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> moveSecondWidgetDown() async {
    await _navigation.openOverview();
    await _driver.tapText('Edit Overview', within: OverviewScreen);
    final grips = _driver.inside(
      EditOverviewSheet,
      find.byIcon(Icons.drag_indicator),
    );
    await _driver.waitFor(grips);
    await _driver.dragPast(grips.at(1), grips.at(3), _pastRow);
    await _driver.tapButton('Done', within: EditOverviewSheet);
  }
}

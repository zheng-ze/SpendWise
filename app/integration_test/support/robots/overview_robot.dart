import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/overview/overview_edit_sheet.dart';
import 'package:spendwise/ui/overview/overview_screen.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import '../settle.dart';
import 'navigation_robot.dart';

const _dragTime = Duration(milliseconds: 600);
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
    final tester = _driver.tester;
    final from = tester.getCenter(grips.at(1));
    final to = tester.getCenter(grips.at(3)) + _pastRow;
    await tester.timedDragFrom(from, to - from, _dragTime);
    await tester.settle();
    await _driver.tapButton('Done', within: EditOverviewSheet);
  }
}

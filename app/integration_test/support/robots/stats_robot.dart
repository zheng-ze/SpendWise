import 'package:spendwise/ui/stats/trends_flow.dart';

import '../flow_app.dart';
import '../screen_driver.dart';

class StatsRobot {
  new(FlowApp app) : _driver = ScreenDriver(app.tester);

  final ScreenDriver _driver;

  Future<void> expectTrends() =>
      _driver.waitFor(_driver.shownText('Trends', within: TrendsFlow));

  Future<void> openCategory(String name) =>
      _driver.tapText(name, within: TrendsFlow);

  Future<void> revealEntry(String name) => _driver.scrollTo(
    _driver.shownText(name, within: TrendsFlow),
    within: TrendsFlow,
  );
}

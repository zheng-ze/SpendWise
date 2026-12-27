import '../flow_app.dart';
import '../screen_driver.dart';

class BootRobot {
  new(FlowApp app) : _driver = ScreenDriver(app.tester);

  final ScreenDriver _driver;

  Future<void> expectLoadFailure() =>
      _driver.waitFor(_driver.shownText("Couldn't load your data"));

  Future<void> retry() => _driver.tapText('Try again');
}

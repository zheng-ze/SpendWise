import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/inputs/amount_field.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_content.dart';
import 'package:spendwise/ui/plans/plan_form/plan_form.dart';
import 'package:spendwise/ui/plans/plan_list/plans_list_view.dart';

import '../flow_app.dart';
import '../screen_driver.dart';
import 'navigation_robot.dart';

class PlansRobot {
  new(FlowApp app)
    : _driver = ScreenDriver(app.tester),
      _navigation = NavigationRobot(app);

  final ScreenDriver _driver;
  final NavigationRobot _navigation;

  Future<void> openPlan(String planID) async {
    await _navigation.openPlans();
    await _driver.tapKey('plan-$planID', within: PlansRoot);
  }

  Future<void> changeAmount(String amount) async {
    await _driver.tapText('Edit plan', within: PlanDetailContent);
    final field = _driver.inside(PlanForm, find.byType(AmountField));
    await _driver.type(field, amount);
    await _driver.tapButton('Save plan', within: PlanForm);
  }

  Future<void> deletePlan() async {
    await _driver.tapText('Delete plan', within: PlanDetailContent);
    await _driver.confirmDelete();
  }
}

import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testFailedBuildIsNotRetried('Plan list', planListViewModelProvider);
}

import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_screen.dart';

class PlanDetailRoute extends AppPageRoute<Object?> {
  PlanDetailRoute({required String planID})
    : super(builder: (_) => PlanDetailScreen(planID: planID));
}

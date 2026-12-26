import 'package:integration_test/integration_test.dart';

import 'flows/account_flows.dart';
import 'flows/boot_flows.dart';
import 'flows/budget_flows.dart';
import 'flows/category_flows.dart';
import 'flows/entry_flows.dart';
import 'flows/history_flows.dart';
import 'flows/import_flows.dart';
import 'flows/plan_flows.dart';
import 'flows/preference_flows.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  entryFlows();
  planFlows();
  importFlows();
  accountFlows();
  bootFlows();
  budgetFlows();
  categoryFlows();
  historyFlows();
  preferenceFlows();
}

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
import 'support/flow_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  flowGroup('entries', entryFlows);
  flowGroup('plans', planFlows);
  flowGroup('imports', importFlows);
  flowGroup('accounts', accountFlows);
  flowGroup('boot', bootFlows);
  flowGroup('budgets', budgetFlows);
  flowGroup('categories', categoryFlows);
  flowGroup('history', historyFlows);
  flowGroup('preferences', preferenceFlows);
}

import 'package:spendwise/ui/accounts/accounts_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testFailedBuildIsNotRetried('Accounts', accountsViewModelProvider);
}

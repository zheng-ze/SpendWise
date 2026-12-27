import 'package:spendwise/ui/transactions/transactions_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testFailedBuildIsNotRetried('History', transactionsViewModelProvider(null));
}

import 'package:spendwise/ui/overview/overview_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testMissingLedgerBuildIsNotRetried('Overview', overviewViewModelProvider);
  testMissingQueriesFailDescriptively('Overview', overviewViewModelProvider);
}

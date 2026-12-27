import 'package:spendwise/ui/settings/category/category_list_view_model.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_view_model.dart';

import '../../support/view_model_failure_probe.dart';

void main() {
  testFailedBuildIsNotRetried('Category list', categoryListViewModelProvider);
  testFailedBuildIsNotRetried('Recycle bin', recycleBinViewModelProvider);
}

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/boot/compute_runner.dart';

typedef AnalysisRunner = Future<List<AnalysisItem>> Function(LedgerView state);

Future<List<AnalysisItem>> syncComputeRunner(LedgerView state) async {
  return analysisItems(state);
}

Future<List<AnalysisItem>> isolateComputeRunner(LedgerView state) {
  return runInIsolate(() => analysisItems(state));
}

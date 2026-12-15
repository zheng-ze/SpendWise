import 'dart:isolate';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';

typedef ComputeRunner = Future<List<AnalysisItem>> Function(LedgerView state);

Future<List<AnalysisItem>> syncComputeRunner(LedgerView state) async {
  return analysisItems(state);
}

Future<List<AnalysisItem>> isolateComputeRunner(LedgerView state) {
  // Must not capture the calling instance; it would not send.
  return Isolate.run(() => analysisItems(state));
}

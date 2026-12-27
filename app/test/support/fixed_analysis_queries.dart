import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/ledger/analysis_queries.dart';

class FixedAnalysisQueries extends AnalysisQueriesNotifier {
  new(this.queries);

  final AnalysisQueries? queries;

  @override
  AnalysisQueries? build() {
    final fixed = queries;
    return fixed == null ? null : adopt(fixed);
  }
}

AnalysisReadsNotifier Function() fixedOrLiveQueries(AnalysisQueries? fixed) =>
    fixed == null
    ? AnalysisQueriesNotifier.new
    : () => FixedAnalysisQueries(fixed);

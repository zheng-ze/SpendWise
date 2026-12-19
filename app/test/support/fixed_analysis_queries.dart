import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis_queries.dart';

class FixedAnalysisQueries extends AnalysisQueriesNotifier {
  FixedAnalysisQueries(this.queries);

  final AnalysisQueries? queries;

  @override
  AnalysisQueries? build() {
    final fixed = queries;
    return fixed == null ? null : adopt(fixed);
  }
}

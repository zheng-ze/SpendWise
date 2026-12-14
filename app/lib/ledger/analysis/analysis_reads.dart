import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';

abstract interface class AnalysisReads {
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query);

  Future<void> retry();
}

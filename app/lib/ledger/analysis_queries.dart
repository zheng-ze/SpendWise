import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';

class AnalysisQueries extends AnalysisQueriesBase implements AnalysisReads {
  AnalysisQueries({
    required super.ledger,
    required super.cache,
    required super.today,
    super.rules,
  });
}

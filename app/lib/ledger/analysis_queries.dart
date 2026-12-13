import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/analysis_ledger_reads.dart';
import 'package:spendwise/ledger/analysis_mixed_reads.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';

class AnalysisQueries extends AnalysisQueriesBase
    with AnalysisLedgerReads, AnalysisMixedReads
    implements AnalysisReads {
  AnalysisQueries({
    required super.ledger,
    required super.cache,
    required super.today,
    super.rules,
  });
}

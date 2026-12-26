import 'package:analysis/analysis_reads.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

abstract class AnalysisReadsNotifier extends Notifier<AnalysisReads?> {
  @override
  bool updateShouldNotify(AnalysisReads? previous, AnalysisReads? next) {
    return true;
  }
}

final analysisQueriesProvider =
    NotifierProvider<AnalysisReadsNotifier, AnalysisReads?>(
      () => throw const ProviderNotBound('analysisQueriesProvider'),
    );

import 'package:analysis/analysis_reads.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/boot/ledger_reads.dart';

LedgerReads requireLedger(LedgerReads? current, Object owner) {
  if (current == null) {
    throw LedgerNotReady('$owner requires a ready ledger.');
  }
  return current;
}

LedgerView requireLedgerView(LedgerReads? current, Object owner) =>
    requireLedger(current, owner).state;

AnalysisReads requireReads(AnalysisReads? queries, Object owner) {
  if (queries == null) {
    throw LedgerNotReady('$owner requires ready analysis queries.');
  }
  return queries;
}

mixin LedgerBackedNotifier<T> on AsyncNotifier<T> {
  LedgerReads get ledger =>
      requireLedger(ref.read(ledgerReadsProvider), runtimeType);

  AnalysisReads get analysisQueries =>
      requireReads(ref.read(analysisQueriesProvider), runtimeType);

  void updateState(T Function(T current) apply) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(apply(current));
  }
}

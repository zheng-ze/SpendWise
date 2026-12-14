import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_reads.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_session.dart';

// MARK: - Requirements

LedgerSession requireLedgerSession(Ref ref, Object owner) {
  final current = ref.watch(ledgerSessionProvider);
  if (current == null) {
    throw StateError('$owner requires a ready ledger.');
  }
  return current;
}

AnalysisReads requireReads(AnalysisReads? queries, Object owner) {
  if (queries == null) {
    throw StateError('$owner requires ready analysis queries.');
  }
  return queries;
}

AnalysisReads requireAnalysisReads(Ref ref, Object owner) =>
    requireReads(ref.watch(analysisQueriesProvider), owner);

// MARK: - LedgerBackedNotifier
mixin LedgerBackedNotifier<T> on AsyncNotifier<T> {
  Ledger get ledger => requireLedgerSession(ref, runtimeType).ledger;

  AnalysisReads get analysisQueries => requireAnalysisReads(ref, runtimeType);

  void updateState(T Function(T current) apply) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(apply(current));
  }
}

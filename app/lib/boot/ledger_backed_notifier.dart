import 'package:analysis/analysis_reads.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_session.dart';

LedgerSession requireLedgerSession(LedgerSession? current, Object owner) {
  if (current == null) {
    throw LedgerNotReady('$owner requires a ready ledger.');
  }
  return current;
}

LedgerView requireLedgerView(LedgerSession? current, Object owner) =>
    requireLedgerSession(current, owner).ledger.state;

AnalysisReads requireReads(AnalysisReads? queries, Object owner) {
  if (queries == null) {
    throw LedgerNotReady('$owner requires ready analysis queries.');
  }
  return queries;
}

mixin LedgerBackedNotifier<T> on AsyncNotifier<T> {
  Ledger get ledger =>
      requireLedgerSession(ref.read(ledgerSessionProvider), runtimeType).ledger;

  AnalysisReads get analysisQueries =>
      requireReads(ref.read(analysisQueriesProvider), runtimeType);

  void updateState(T Function(T current) apply) {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(apply(current));
  }
}

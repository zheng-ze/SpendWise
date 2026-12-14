import 'package:equatable/equatable.dart';

import 'package:spendwise/ledger/analysis/analysis_query_result.dart';

// MARK: - SectionState

sealed class SectionState<T> extends Equatable {
  const SectionState();

  T? get valueOrNull => switch (this) {
    SectionReady(:final value) => value,
    _ => null,
  };

  @override
  List<Object?> get props => const [];
}

final class SectionLoading<T> extends SectionState<T> {
  const SectionLoading();
}

final class SectionReady<T> extends SectionState<T> {
  const SectionReady(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

final class SectionFailed<T> extends SectionState<T> {
  const SectionFailed();
}

// MARK: - Readiness

enum SectionReadiness { failed, loading, ready }

/// The one definition of read readiness. A failed read wins over any value, so
/// a section never renders stale data beside its error. Otherwise the section
/// is ready only when every read is ready and current at the ledger revision.
/// Each section is judged on its own, so sections may briefly show different
/// revisions.
SectionReadiness readinessOf(
  Iterable<AnalysisQueryResult<Object?>> reads,
  int revision,
) {
  final failed = reads.any((read) => read.state == AnalysisQueryState.failed);
  if (failed) return SectionReadiness.failed;
  final ready = reads.every((read) => read.isReadyAt(revision));
  return ready ? SectionReadiness.ready : SectionReadiness.loading;
}

// MARK: - Combinators

SectionState<T> sectionStateOf<V, T>(
  AnalysisQueryResult<V> read,
  int revision,
  T Function(V value) map,
) => _combine([read], revision, () => map(read.value as V));

SectionState<R> combine2<A, B, R>(
  AnalysisQueryResult<A> a,
  AnalysisQueryResult<B> b,
  int revision,
  R Function(A a, B b) map,
) => _combine([a, b], revision, () => map(a.value as A, b.value as B));

SectionState<R> combine3<A, B, C, R>(
  AnalysisQueryResult<A> a,
  AnalysisQueryResult<B> b,
  AnalysisQueryResult<C> c,
  int revision,
  R Function(A a, B b, C c) map,
) => _combine(
  [a, b, c],
  revision,
  () => map(a.value as A, b.value as B, c.value as C),
);

SectionState<R> _combine<R>(
  List<AnalysisQueryResult<Object?>> reads,
  int revision,
  R Function() build,
) => switch (readinessOf(reads, revision)) {
  SectionReadiness.failed => SectionFailed<R>(),
  SectionReadiness.loading => SectionLoading<R>(),
  SectionReadiness.ready => SectionReady<R>(build()),
};

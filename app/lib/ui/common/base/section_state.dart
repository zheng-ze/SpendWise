import 'package:analysis/analysis_query_result.dart';
import 'package:equatable/equatable.dart';

// MARK: - SectionState

sealed class SectionState<T> extends Equatable {
  const SectionState();

  T? get valueOrNull => switch (this) {
    SectionReady(:final value) => value,
    SectionLoading() || SectionFailed() => null,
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

/// The failed or loading state for [reads], or null when every read is ready
/// and the caller can build its ready value. Sections that combine several
/// reads use it directly; one read goes through [sectionStateOf].
SectionState<R>? unreadySectionOf<R>(
  Iterable<AnalysisQueryResult<Object?>> reads,
  int revision,
) => switch (readinessOf(reads, revision)) {
  SectionReadiness.failed => SectionFailed<R>(),
  SectionReadiness.loading => SectionLoading<R>(),
  SectionReadiness.ready => null,
};

/// Maps one read once it is ready. A current value that fails [isValid]
/// answered the wrong window or period, so the section is failed rather than
/// loading.
SectionState<T> sectionStateOf<V, T>(
  AnalysisQueryResult<V> read,
  int revision,
  T Function(V value) map, {
  bool Function(V value)? isValid,
}) {
  final unready = unreadySectionOf<T>([read], revision);
  if (unready != null) return unready;
  final value = read.value as V;
  if (isValid != null && !isValid(value)) return SectionFailed<T>();
  return SectionReady(map(value));
}

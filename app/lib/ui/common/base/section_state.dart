import 'package:analysis/analysis_query_result.dart';
import 'package:equatable/equatable.dart';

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

enum SectionReadiness { failed, loading, ready }

SectionReadiness readinessOf(
  Iterable<AnalysisQueryResult<Object?>> reads,
  int revision,
) {
  final failed = reads.any((read) => read.state == AnalysisQueryState.failed);
  if (failed) return SectionReadiness.failed;
  final ready = reads.every((read) => read.isReadyAt(revision));
  return ready ? SectionReadiness.ready : SectionReadiness.loading;
}

SectionState<R>? unreadySectionOf<R>(
  Iterable<AnalysisQueryResult<Object?>> reads,
  int revision,
) => switch (readinessOf(reads, revision)) {
  SectionReadiness.failed => SectionFailed<R>(),
  SectionReadiness.loading => SectionLoading<R>(),
  SectionReadiness.ready => null,
};

SectionState<T> sectionStateOf<V, T>(
  AnalysisQueryResult<V> read,
  int revision,
  T Function(V value) map, {
  bool Function(V value)? isValid,
}) {
  final unready = unreadySectionOf<T>([read], revision);
  if (unready != null) return unready;
  final value = read.value;
  if (value == null) return SectionFailed<T>();
  if (isValid != null && !isValid(value)) return SectionFailed<T>();
  return SectionReady(map(value));
}

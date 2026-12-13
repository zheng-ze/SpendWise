import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/analysis/analysis_query_result.dart';

// MARK: - SectionState

@immutable
sealed class SectionState<T> {
  const SectionState();

  T? get valueOrNull => switch (this) {
    SectionReady(:final value) => value,
    _ => null,
  };
}

final class SectionLoading<T> extends SectionState<T> {
  const SectionLoading();
}

final class SectionReady<T> extends SectionState<T> {
  const SectionReady(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is SectionReady<T> && other.value == value;

  @override
  int get hashCode => Object.hash(SectionReady, value);
}

final class SectionFailed<T> extends SectionState<T> {
  const SectionFailed();
}

// MARK: - Construction

/// A failed read wins over any value, so a section never renders stale data
/// beside its error.
SectionState<T> sectionStateOf<V, T>(
  AnalysisQueryResult<V> read,
  int revision,
  T Function(V value) map,
) {
  if (read.state == AnalysisQueryState.failed) return const SectionFailed();
  final value = read.valueIfCurrentAt(revision);
  return value == null ? const SectionLoading() : SectionReady(map(value));
}

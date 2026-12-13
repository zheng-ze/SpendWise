import 'package:equatable/equatable.dart';

// MARK: - State

enum AnalysisQueryState { ready, loading, failed }

// MARK: - Result

class AnalysisQueryResult<T> extends Equatable {
  const AnalysisQueryResult({
    required this.value,
    required this.state,
    required this.sourceRevision,
    this.failure,
  });

  final T? value;

  final AnalysisQueryState state;

  final int? sourceRevision;

  final Object? failure;

  bool isCurrentAt(int revision) => sourceRevision == revision;

  T? valueIfCurrentAt(int revision) => isCurrentAt(revision) ? value : null;

  bool isReadyAt(int revision) =>
      state == AnalysisQueryState.ready && isCurrentAt(revision);

  T? readyValueAt(int revision) => isReadyAt(revision) ? value : null;

  @override
  List<Object?> get props => [value, state, sourceRevision, failure];
}

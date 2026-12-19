import 'package:equatable/equatable.dart';

enum AnalysisQueryState { ready, loading, failed }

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

  bool isReadyAt(int revision) =>
      state == AnalysisQueryState.ready && isCurrentAt(revision);

  T? readyValueAt(int revision) => isReadyAt(revision) ? value : null;

  @override
  List<Object?> get props => [value, state, sourceRevision, failure];
}

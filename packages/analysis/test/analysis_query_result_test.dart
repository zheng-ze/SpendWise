import 'package:analysis/analysis_query_result.dart';
import 'package:test/test.dart';

void main() {
  test('analysis query results compare state value and revision', () {
    const ready = AnalysisQueryResult<int>(
      value: 7,
      state: AnalysisQueryState.ready,
      sourceRevision: 3,
    );
    const equal = AnalysisQueryResult<int>(
      value: 7,
      state: AnalysisQueryState.ready,
      sourceRevision: 3,
    );
    const stale = AnalysisQueryResult<int>(
      value: 7,
      state: AnalysisQueryState.ready,
      sourceRevision: 4,
    );

    expect(ready, equal);
    expect(ready.hashCode, equal.hashCode);
    expect(ready, isNot(stale));
  });

  test('analysis query results compare their failure payload', () {
    final error = StateError('boom');
    final failed = AnalysisQueryResult<int>(
      value: null,
      state: AnalysisQueryState.failed,
      sourceRevision: null,
      failure: error,
    );
    final same = AnalysisQueryResult<int>(
      value: null,
      state: AnalysisQueryState.failed,
      sourceRevision: null,
      failure: error,
    );
    const noFailure = AnalysisQueryResult<int>(
      value: null,
      state: AnalysisQueryState.failed,
      sourceRevision: null,
    );

    expect(failed, same);
    expect(failed.hashCode, same.hashCode);
    expect(failed, isNot(noFailure));
  });

  test('a result is current and ready only at its own revision', () {
    const ready = AnalysisQueryResult<int>(
      value: 7,
      state: AnalysisQueryState.ready,
      sourceRevision: 3,
    );
    const loading = AnalysisQueryResult<int>(
      value: 7,
      state: AnalysisQueryState.loading,
      sourceRevision: 3,
    );

    expect(ready.isCurrentAt(3), isTrue);
    expect(ready.isCurrentAt(4), isFalse);
    expect(ready.isReadyAt(3), isTrue);
    expect(ready.isReadyAt(4), isFalse);
    expect(loading.isCurrentAt(3), isTrue);
    expect(loading.isReadyAt(3), isFalse);
    expect(ready.readyValueAt(3), 7);
    expect(ready.readyValueAt(4), isNull);
    expect(loading.readyValueAt(3), isNull);
  });
}

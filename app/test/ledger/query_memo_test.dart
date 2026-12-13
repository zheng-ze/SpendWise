import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/query_memo.dart';

const _identity = 'query';
const _revision = 3;

AnalysisQueryResult<int> _read(
  QueryMemo memo,
  int Function() evaluate, {
  String key = 'k',
  int revision = _revision,
  bool cacheReady = true,
  AnalysisQueryState Function()? pendingState,
  Object? Function()? cacheFailure,
}) => memo.read<int>(
  identity: _identity,
  key: key,
  revision: revision,
  evaluate: evaluate,
  cacheReady: cacheReady,
  pendingState: pendingState,
  cacheFailure: cacheFailure,
);

void main() {
  group('QueryMemo', () {
    test('evaluatesOnceForTheSameKey', () {
      final memo = QueryMemo();
      var calls = 0;
      int evaluate() => ++calls;

      final first = _read(memo, evaluate);
      final second = _read(memo, evaluate);

      expect(calls, 1);
      expect(second, same(first));
      expect(first.state, AnalysisQueryState.ready);
      expect(first.sourceRevision, _revision);
    });

    test('evaluatesAgainWhenTheKeyChanges', () {
      final memo = QueryMemo();
      var calls = 0;
      int evaluate() => ++calls;

      _read(memo, evaluate, key: 'a');
      final next = _read(memo, evaluate, key: 'b', revision: 4);

      expect(next.value, 2);
      expect(next.sourceRevision, 4);
    });

    test('failedEvaluationKeepsThePreviousValueAndReportsTheFailure', () {
      final memo = QueryMemo();
      _read(memo, () => 7, key: 'a', revision: 1);
      final boom = StateError('boom');

      final failed = _read(memo, () => throw boom, key: 'b', revision: 2);

      expect(failed.state, AnalysisQueryState.failed);
      expect(failed.value, 7);
      expect(failed.sourceRevision, 1);
      expect(failed.failure, boom);
    });

    test('failedEvaluationWithoutHistoryHasNoValue', () {
      final memo = QueryMemo();

      final failed = _read(memo, () => throw StateError('boom'));

      expect(failed.state, AnalysisQueryState.failed);
      expect(failed.value, isNull);
      expect(failed.sourceRevision, isNull);
    });

    test('aFailedKeyIsNotEvaluatedAgainUntilFailuresAreCleared', () {
      final memo = QueryMemo();
      var calls = 0;
      int failing() {
        calls++;
        throw StateError('boom');
      }

      _read(memo, failing);
      _read(memo, failing);
      expect(calls, 1);

      memo.clearFailures();
      _read(memo, failing);
      expect(calls, 2);
    });

    test('clearFailuresReportsWhetherAnyFailureWasHeld', () {
      final memo = QueryMemo();

      expect(memo.clearFailures(), isFalse);

      _read(memo, () => throw StateError('boom'));

      expect(memo.clearFailures(), isTrue);
      expect(memo.clearFailures(), isFalse);
    });

    test('clearDropsStoredResultsAndFailures', () {
      final memo = QueryMemo();
      var calls = 0;
      int evaluate() => ++calls;
      _read(memo, evaluate);

      memo.clear();
      final again = _read(memo, evaluate);

      expect(again.value, 2);
    });

    test('anUnreadyCacheReportsLoadingWithoutEvaluating', () {
      final memo = QueryMemo();
      var calls = 0;

      final pending = _read(memo, () => ++calls, cacheReady: false);

      expect(calls, 0);
      expect(pending.state, AnalysisQueryState.loading);
      expect(pending.value, isNull);
    });

    test('theCallerDecidesThePendingState', () {
      final memo = QueryMemo();
      final cacheError = StateError('cache');

      final pending = _read(
        memo,
        () => 1,
        cacheReady: false,
        pendingState: () => AnalysisQueryState.failed,
        cacheFailure: () => cacheError,
      );

      expect(pending.state, AnalysisQueryState.failed);
      expect(pending.failure, cacheError);
    });

    test('evictsTheLeastRecentlyUsedIdentityBeyondTheLimit', () {
      final memo = QueryMemo(maxRetained: 2);
      var calls = 0;
      AnalysisQueryResult<int> read(String identity) => memo.read<int>(
        identity: identity,
        key: 'k',
        revision: _revision,
        evaluate: () => ++calls,
      );

      read('a');
      read('b');
      read('a');
      read('c');
      final bAgain = read('b');
      final aStillStored = read('a');

      expect(bAgain.value, 4);
      expect(aStillStored.value, 5);
    });
  });

  group('scopeIdentity', () {
    test('nullScopeIsAll', () {
      expect(scopeIdentity(null), 'all');
    });

    test('idsAreNormalizedDeduplicatedAndSorted', () {
      expect(scopeIdentity({'b', 'a', 'B'}), 'scope:a,b');
    });
  });

  group('AnalysisQueryResult currency', () {
    const result = AnalysisQueryResult<int>(
      value: 5,
      state: AnalysisQueryState.ready,
      sourceRevision: 2,
    );

    test('isCurrentAtMatchesOnlyItsSourceRevision', () {
      expect(result.isCurrentAt(2), isTrue);
      expect(result.isCurrentAt(3), isFalse);
    });

    test('valueIfCurrentAtHidesAStaleValue', () {
      expect(result.valueIfCurrentAt(2), 5);
      expect(result.valueIfCurrentAt(3), isNull);
    });

    test('readyValueAtNeedsReadyStateAndCurrentRevision', () {
      const loading = AnalysisQueryResult<int>(
        value: 5,
        state: AnalysisQueryState.loading,
        sourceRevision: 2,
      );
      expect(result.isReadyAt(2), isTrue);
      expect(result.readyValueAt(2), 5);
      expect(result.readyValueAt(3), isNull);
      expect(loading.isReadyAt(2), isFalse);
      expect(loading.readyValueAt(2), isNull);
    });
  });
}

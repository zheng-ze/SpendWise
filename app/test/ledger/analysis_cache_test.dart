import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:test_support/test_support.dart';

import '../support/recording_app_logger.dart';

LedgerView _stateWithExpense(String amount) {
  final state = LedgerState();
  final account = testAccount();
  state
    ..addAccount(account)
    ..addEntry(
      Entry(
        date: DateTime.utc(2026),
        amount: Decimal.parse(amount),
        name: 'e',
        sourceID: account.id,
      ),
    );
  return state;
}

class _ManualRunner {
  final List<Completer<List<AnalysisItem>>> pending = [];

  Future<List<AnalysisItem>> call(LedgerView state) {
    final completer = Completer<List<AnalysisItem>>();
    pending.add(completer);
    return completer.future;
  }
}

AnalysisItem _item(int amount) => AnalysisItem(
  bucketID: null,
  amount: Decimal.fromInt(amount),
  date: DateTime.utc(2026),
  kind: CategoryKind.expense,
);

void main() {
  test('initialValuesLeaveTheFirstRefreshWorkToDo', () {
    final cache = AnalysisCache();

    expect(cache.items, isEmpty);
    expect(cache.itemsRevision, 0);
    expect(cache.isRefreshing(0), isFalse);
  });

  test('refreshComputesOnFirstCall', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);

    unawaited(cache.refresh(_stateWithExpense('-10'), sourceRevision: 1));

    expect(runner.pending, hasLength(1));
    expect(cache.isRefreshing(1), isTrue);
  });

  test('refreshIsNoOpWhenRevisionUnchanged', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final state = _stateWithExpense('-10');

    unawaited(cache.refresh(state, sourceRevision: 1));
    runner.pending.single.complete(const []);
    await pumpEventQueue();

    unawaited(cache.refresh(state, sourceRevision: 1));

    expect(runner.pending, hasLength(1));
    expect(cache.isRefreshing(1), isFalse);
  });

  test('refreshSharesTheRunningComputeForTheSameRevision', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final state = _stateWithExpense('-10');

    unawaited(cache.refresh(state, sourceRevision: 1));
    unawaited(cache.refresh(state, sourceRevision: 1));

    expect(runner.pending, hasLength(1));
  });

  test('refreshRecomputesForANewRevision', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final state = _stateWithExpense('-10');

    unawaited(cache.refresh(state, sourceRevision: 1));
    runner.pending.single.complete(const []);
    await pumpEventQueue();

    unawaited(cache.refresh(state, sourceRevision: 2));

    expect(runner.pending, hasLength(2));
  });

  test('staleComputeResultIsDiscarded', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final state = _stateWithExpense('-10');
    final fromA = [_item(1)];
    final fromB = [_item(2)];

    unawaited(cache.refresh(state, sourceRevision: 1));
    unawaited(cache.refresh(state, sourceRevision: 2));

    expect(runner.pending, hasLength(2));

    runner.pending[1].complete(fromB);
    await pumpEventQueue();
    runner.pending[0].complete(fromA);
    await pumpEventQueue();

    expect(cache.items, fromB);
  });

  test('itemsRevisionBumpsOnlyOnAcceptedResult', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final state = _stateWithExpense('-10');

    unawaited(cache.refresh(state, sourceRevision: 1));
    unawaited(cache.refresh(state, sourceRevision: 2));

    runner.pending[1].complete(const []);
    await pumpEventQueue();
    final afterAccepted = cache.itemsRevision;

    runner.pending[0].complete(const []);
    await pumpEventQueue();

    expect(afterAccepted, 1);
    expect(cache.itemsRevision, 1);
  });

  test('aFailedComputeNotifiesAndStopsRefreshing', () async {
    final runner = _ManualRunner();
    final logger = RecordingAppLogger();
    final cache = AnalysisCache(runner: runner.call, logger: logger);
    var notifications = 0;
    cache.addListener(() => notifications++);

    unawaited(cache.refresh(_stateWithExpense('-10'), sourceRevision: 1));
    runner.pending.single.completeError(StateError('boom'));
    await pumpEventQueue();

    expect(logger.errors.single.error, isA<StateError>());
    expect(cache.lastFailure?.sourceRevision, 1);
    expect(cache.isRefreshing(1), isFalse);
    expect(notifications, 1);
  });

  test('refreshAfterDisposeDoesNothing', () async {
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call)..dispose();

    await cache.refresh(_stateWithExpense('-10'), sourceRevision: 1);

    expect(runner.pending, isEmpty);
  });

  test('syncFallbackComputesInline', () async {
    final cache = AnalysisCache(runner: syncComputeRunner);

    unawaited(cache.refresh(_stateWithExpense('-10'), sourceRevision: 1));
    await pumpEventQueue();

    expect(cache.items, hasLength(1));
    expect(cache.items.single.amount, Decimal.fromInt(10));
    expect(cache.itemsRevision, 1);
  });

  test('isolateRunnerRoundTripsDecimalMoney', () async {
    final cache = AnalysisCache();

    await cache.refresh(_stateWithExpense('-1234.56'), sourceRevision: 1);

    expect(cache.items, hasLength(1));
    expect(cache.items.single.amount, Decimal.parse('1234.56'));
    expect(cache.items.single.kind, CategoryKind.expense);
  });
}

import 'dart:async';

import 'package:drift/drift.dart';

enum GatePoint { beforeBegin, beforeCommit }

class GatedSaves extends QueryInterceptor {
  new({this.gate = GatePoint.beforeBegin});

  final GatePoint gate;

  final Set<QueryExecutor> _gated = Set.identity();

  final Set<QueryExecutor> _doomed = Set.identity();

  Completer<bool>? _waiting;

  bool get isWaiting => _waiting != null;

  void succeed() => _release(fails: false);

  void fail() => _release(fails: true);

  @override
  Future<bool> ensureOpen(
    QueryExecutor executor,
    QueryExecutorUser user,
  ) async {
    final isNewTransaction =
        executor is TransactionExecutor && _gated.add(executor);
    if (isNewTransaction && gate == GatePoint.beforeBegin) {
      final fails = await _wait();
      if (fails) _doomed.add(executor);
    }
    final opened = await executor.ensureOpen(user);
    return opened;
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    var fails = _doomed.remove(inner);
    if (gate == GatePoint.beforeCommit) fails = await _wait();
    if (fails) throw const _InjectedSaveFailure();
    await inner.send();
  }

  Future<bool> _wait() {
    if (_waiting != null) throw StateError('A save is already waiting.');
    final waiting = Completer<bool>();
    _waiting = waiting;
    return waiting.future;
  }

  void _release({required bool fails}) {
    final waiting = _waiting;
    if (waiting == null) throw StateError('No save is waiting.');
    _waiting = null;
    waiting.complete(fails);
  }
}

class _InjectedSaveFailure implements Exception {
  const new();

  @override
  String toString() => 'injected save failure';
}

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';

void main() {
  test('a barrier failure reports its message and keeps the cause', () {
    final cause = StateError('disk full');
    final failure = PersistenceBarrierFailure('write failed', cause: cause);

    expect(failure.toString(), 'PersistenceBarrierFailure: write failed');
    expect(failure.cause, cause);
    expect(failure.stackTrace, isNull);
  });

  test('a disposed store failure names itself', () {
    const failure = StoreDisposedFailure();

    expect(
      failure.toString(),
      'StoreDisposedFailure: the ledger store is disposed.',
    );
  });
}

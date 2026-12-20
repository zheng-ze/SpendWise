import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  final checking = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );
  final savings = Account(
    id: 'a0000000-0000-0000-0000-000000000002',
    name: 'Savings',
    type: AccountType.savings,
  );

  group('snapshot', () {
    test('is a LedgerState holding the same rows', () {
      final state = LedgerState()..addAccount(checking);

      final copy = state.snapshot();

      expect(copy.moneySources.keys, state.moneySources.keys);
    });

    test('does not follow later mutations of the source', () {
      final state = LedgerState()..addAccount(checking);
      final copy = state.snapshot();

      state.addAccount(savings);

      expect(copy.moneySources, isNot(contains(savings.id)));
    });

    test('does not write through to the source', () {
      final state = LedgerState()..addAccount(checking);
      final copy = state.snapshot();

      copy.addAccount(savings);

      expect(state.moneySources, isNot(contains(savings.id)));
    });
  });

  group('transaction', () {
    test('returns the body result and keeps its mutations', () {
      final state = LedgerState();

      final changes = state.transaction(() => state.addAccount(checking));

      expect(changes, isNotEmpty);
      expect(state.moneySources, contains(checking.id));
    });

    test('restores the earlier contents and rethrows when the body throws', () {
      final state = LedgerState()..addAccount(checking);

      expect(
        () => state.transaction(() {
          state.addAccount(savings);
          throw StateError('boom');
        }),
        throwsStateError,
      );

      expect(state.moneySources.keys, [checking.id]);
    });

    test('rejects a body that returns a future', () {
      final state = LedgerState();

      expect(
        () => state.transaction(Future<void>.value),
        throwsA(isA<AsyncTransactionBody>()),
      );
    });

    test('a rejected async body leaves the state unchanged', () {
      final state = LedgerState();
      final before = state.snapshot();

      expect(
        () => state.transaction(() async => state.addAccount(checking)),
        throwsA(isA<AsyncTransactionBody>()),
      );

      expect(state.moneySources, before.moneySources);
    });

    test('the async body failure prints its reason', () {
      expect(
        const AsyncTransactionBody().toString(),
        contains('must not be async'),
      );
    });
  });
}

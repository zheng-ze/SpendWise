import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

void main() {
  final a = uuid(1);
  final b = uuid(2);

  final violatesClause21 = throwsA(
    isA<LedgerInvariantViolation>().having(
      (error) => error.message,
      'message',
      contains('invariant 21'),
    ),
  );

  LedgerState replayed(Entry stored) => LedgerState.replaying([
    UpsertAccount(account(a)),
    UpsertAccount(account(b)),
    UpsertEntry(stored),
  ]);

  Entry transfer(Decimal amount) =>
      entry(amount: amount, sourceID: a, destinationID: b);

  test('a saved negative transfer fails to load', () {
    expect(() => replayed(transfer(money(-1))), violatesClause21);
  });

  test('a saved negative transfer in the bin fails to load', () {
    final binned = transfer(
      money(-1),
    ).settingLifecycle(LifecycleState.archived);

    expect(() => replayed(binned), violatesClause21);
  });

  test('a saved positive transfer loads', () {
    expect(() => replayed(transfer(money(1))), returnsNormally);
  });

  test('a saved negative expense loads', () {
    expect(
      () => replayed(entry(amount: money(-1), sourceID: a)),
      returnsNormally,
    );
  });
}

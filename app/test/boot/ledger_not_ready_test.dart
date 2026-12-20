import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';

void main() {
  test('the failure prints its message', () {
    expect(
      const LedgerNotReady('Owner requires a ready ledger.').toString(),
      'Owner requires a ready ledger.',
    );
  });
}

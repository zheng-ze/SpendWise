import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:test_support/src/ledger_properties/apply_ledger_op.dart';
import 'package:test_support/src/ledger_properties/ledger_behavior.dart';
import 'package:test_support/src/ledger_properties/ledger_op.dart';
import 'package:test_support/src/ledger_properties/property_fixture.dart';

Arbitrary<List<LedgerOp>> ledgerOps({int maxLength = 60}) =>
    list(_ledgerOp(), maxLength: maxLength);

LedgerState ledgerAfter(List<LedgerOp> ops) {
  final ledger = propertyFixture();
  for (final op in ops) {
    applyIfAccepted(ledger, op);
  }
  return ledger;
}

Arbitrary<LedgerOp> _ledgerOp() => combine2(
  integer(min: 0, max: LedgerOpKind.values.length - 1),
  ledgerPicks(),
).map((parts) => LedgerOp(LedgerOpKind.values[parts.$1], parts.$2));

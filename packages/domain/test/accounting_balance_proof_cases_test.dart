import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';
import 'package:test_support/test_support.dart';

import 'generated/balance_cases.g.dart';

List<Entry> _entries(BalanceCase balanceCase) => [
  for (final row in balanceCase.entries)
    entry(
      amount: dec(row.amount),
      sourceID: row.source,
      destinationID: row.destination,
    ),
];

typedef _Applies = bool Function(Entry entry, Set<String> sourceIDs);

bool _sourceOnly(Entry entry, Set<String> sourceIDs) =>
    sourceIDs.contains(entry.sourceID);

Decimal _balanceWith(_Applies applies, String of, BalanceCase balanceCase) {
  final holderID = normalizedID(of);
  final holders = balanceCase.holders.toSet();
  var total = Decimal.zero;
  for (final row in _entries(balanceCase)) {
    if (!applies(row, holders)) continue;

    if (row.destinationID == holderID) total += row.amount;
    if (row.sourceID != holderID) continue;

    total += row.isTransfer ? -row.amount : row.amount;
  }
  return total;
}

bool _disagrees(_Applies applies, BalanceCase balanceCase) =>
    balanceCase.balances.any(
      (row) =>
          _balanceWith(applies, row.holder, balanceCase) != dec(row.balance),
    );

Iterable<BalanceCase> _caughtBy(_Applies applies) =>
    balanceCases.where((balanceCase) => _disagrees(applies, balanceCase));

void _expectCase(BalanceCase balanceCase) {
  final entries = _entries(balanceCase);
  final holders = balanceCase.holders.toSet();

  expect([
    for (final row in entries) Accounting.applies(row, holders),
  ], balanceCase.applied);
  for (final (:holder, :balance) in balanceCase.balances) {
    expect(
      Accounting.balance(of: holder, entries: entries, sourceIDs: holders),
      dec(balance),
      reason: holder,
    );
  }
}

void main() {
  group('proof cases', () {
    for (final balanceCase in balanceCases) {
      test(balanceCase.name, () => _expectCase(balanceCase));
    }
  });

  group('a balance built on applies', () {
    test('matches every case with the real one', () {
      expect(_caughtBy(Accounting.applies), isEmpty);
    });

    test('is caught when applies checks only the source', () {
      expect(_caughtBy(_sourceOnly), isNotEmpty);
    });
  });
}

import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

Entry _entry(SystemEntryKind? systemKind) => Entry(
  id: uuid(2),
  date: DateTime.utc(2026),
  amount: money(5),
  name: 'Opening balance',
  sourceID: uuid(1),
  includeInAnalysis: false,
  systemKind: systemKind,
);

LedgerState _ledger(SystemEntryKind? systemKind) => LedgerState()
  ..addAccount(account(uuid(1)))
  ..addEntry(_entry(systemKind));

void main() {
  const changes = <(SystemEntryKind?, SystemEntryKind?)>[
    (SystemEntryKind.openingBalance, null),
    (SystemEntryKind.openingBalance, SystemEntryKind.balanceAdjustment),
    (null, SystemEntryKind.openingBalance),
  ];

  for (final (stored, requested) in changes) {
    test('an update cannot move the system kind $stored to $requested', () {
      final ledger = _ledger(stored);

      expect(
        () => ledger.updateEntry(_entry(requested)),
        throwsA(SystemEntryLocked(uuid(2))),
      );
      expect(ledger.entries[uuid(2)], _entry(stored));
    });
  }
}

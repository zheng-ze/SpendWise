import 'package:domain/domain.dart';
import 'package:test/test.dart';

String _uuid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

final Map<String, MoneySource> _sources = {
  for (final n in [1, 2])
    _uuid(n): MoneySource.account(
      Account(id: _uuid(n), name: 'Account $n', type: AccountType.cash),
    ),
};

Entry _system(SystemEntryKind kind, {String? destinationID}) => Entry(
  id: _uuid(3),
  date: DateTime.utc(2026),
  amount: Decimal.fromInt(250),
  name: 'Opening balance',
  sourceID: _uuid(1),
  destinationID: destinationID,
  includeInAnalysis: false,
  systemKind: kind,
);

void main() {
  for (final kind in SystemEntryKind.values) {
    group('a ${kind.name} entry with a destination', () {
      final transfer = _system(kind, destinationID: _uuid(2));

      test('cannot be added', () {
        final state = LedgerState(moneySources: _sources);

        expect(
          () => state.addEntry(transfer),
          throwsA(SystemEntryLocked(_uuid(3))),
        );
        expect(state.entries, isEmpty);
      });

      test('cannot come from an update', () {
        final state = LedgerState(moneySources: _sources)
          ..addEntry(_system(kind));

        expect(
          () => state.updateEntry(transfer),
          throwsA(SystemEntryLocked(_uuid(3))),
        );
        expect(state.entries[_uuid(3)]!.destinationID, isNull);
      });

      test('violates the invariants', () {
        final state = LedgerState(
          moneySources: _sources,
          entries: {transfer.id: transfer},
        );

        expect(
          state.assertInvariants,
          throwsA(isA<LedgerInvariantViolation>()),
        );
      });
    });
  }
}

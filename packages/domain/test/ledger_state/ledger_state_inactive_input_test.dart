import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/builders.dart';

const List<LifecycleState> _neverStored = [
  LifecycleState.referenceOnly,
  LifecycleState.tombstoned,
];

const List<LifecycleState> _neverLive = [
  LifecycleState.archived,
  ..._neverStored,
];

LedgerState _ledger() => LedgerState()..addAccount(account(uuid(1)));

Matcher _rejects(String id) => throwsA(InactiveReference(id));

void main() {
  for (final lifecycle in _neverStored) {
    group('a ${lifecycle.label} row', () {
      test('is not added as an account', () {
        final added = account(uuid(2), lifecycle: lifecycle);

        expect(() => _ledger().addAccount(added), _rejects(uuid(2)));
      });

      test('is not added as a pocket', () {
        final added = pocket(uuid(2), lifecycle: lifecycle);

        expect(() => _ledger().addPocket(added, uuid(1)), _rejects(uuid(2)));
      });

      test('is not added as a category', () {
        final added = category(uuid(2), lifecycle: lifecycle);

        expect(() => _ledger().addCategory(added), _rejects(uuid(2)));
      });
    });
  }

  for (final lifecycle in _neverLive) {
    group('a ${lifecycle.label} entry', () {
      final given = entry(id: uuid(3), sourceID: uuid(1));
      final inactive = given.settingLifecycle(lifecycle);

      test('is not added', () {
        final ledger = _ledger();

        expect(() => ledger.addEntry(inactive), _rejects(uuid(3)));
        expect(ledger.entries, isEmpty);
      });

      test('does not replace a live entry', () {
        final ledger = _ledger()..addEntry(given);

        expect(() => ledger.updateEntry(inactive), _rejects(uuid(3)));
        expect(ledger.entries, {uuid(3): given});
      });
    });
  }
}

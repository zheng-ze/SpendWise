import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  final account = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );

  group('LedgerView.of', () {
    test('is not a LedgerState', () {
      final view = LedgerView.of(LedgerState());

      expect(view, isNot(isA<LedgerState>()));
    });

    test('reflects later mutations of the source state', () {
      final state = LedgerState();
      final view = LedgerView.of(state);

      state.addAccount(account);

      expect(view.moneySources, contains(account.id));
    });

    test('exposes read-only collections', () {
      final view = LedgerView.of(LedgerState());

      expect(() => view.entries.clear(), throwsUnsupportedError);
    });
  });
}

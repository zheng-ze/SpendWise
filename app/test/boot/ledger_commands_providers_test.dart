import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';

void main() {
  final account = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );

  ProviderContainer containerFor(Ledger? ledger) {
    final container = ProviderContainer(
      overrides: [ledgerProvider.overrideWithValue(ledger)],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('command providers', () {
    test('act on the ready ledger', () {
      final ledger = Ledger();
      final container = containerFor(ledger);

      container.read(accountCommandsProvider).addAccount(account);

      expect(ledger.state.moneySources, contains(account.id));
    });

    test('do not expose the ledger or its state', () {
      final container = containerFor(Ledger());

      expect(container.read(entryCommandsProvider), isNot(isA<Ledger>()));
      expect(container.read(planCommandsProvider), isNot(isA<Ledger>()));
    });

    test('fail before the ledger is ready', () {
      final container = containerFor(null);

      expect(
        () => container.read(entryCommandsProvider),
        throwsA(
          predicate((Object e) => '$e'.contains('require a ready ledger')),
        ),
      );
    });
  });
}

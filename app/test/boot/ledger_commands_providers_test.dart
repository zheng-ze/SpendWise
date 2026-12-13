import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';

void main() {
  group('command providers', () {
    test('resolve to the ready ledger', () {
      final ledger = Ledger();
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(ledger)],
      );
      addTearDown(container.dispose);

      expect(container.read(entryCommandsProvider), same(ledger));
      expect(container.read(accountCommandsProvider), same(ledger));
      expect(container.read(categoryCommandsProvider), same(ledger));
      expect(container.read(planCommandsProvider), same(ledger));
      expect(container.read(budgetCommandsProvider), same(ledger));
    });

    test('fail before the ledger is ready', () {
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      expect(() => container.read(entryCommandsProvider), throwsA(anything));
    });
  });
}

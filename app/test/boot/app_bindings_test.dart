import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/boot/provider_not_bound.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';

import '../support/boot_ready.dart';
import '../support/in_memory_ledger_store.dart';

final _bound = <String, ProviderListenable<Object?>>{
  'appPhaseProvider': appPhaseProvider,
  'bootControlsProvider': bootControlsProvider,
  'moneyManagerImporterProvider': moneyManagerImporterProvider,
  'importFilePickerProvider': importFilePickerProvider,
};

Matcher _notBound(String name) {
  final message =
      '$name has no binding. app/lib/boot/app_bindings.dart binds it.';
  final error = isA<ProviderNotBound>()
      .having((e) => e.providerName, 'providerName', name)
      .having((e) => e.toString(), 'toString', message);
  return isA<ProviderException>().having(
    (e) => e.exception,
    'exception',
    error,
  );
}

ProviderContainer _boundContainer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = InMemoryLedgerStore(hasSeeded: true);
  final container = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(store),
      databaseConnectionProvider.overrideWith(
        (ref) async => NativeDatabase.memory(),
      ),
      ...appBindings(),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  for (final MapEntry(key: name, value: provider) in _bound.entries) {
    test('$name throws until it is bound', () {
      final container = ProviderContainer.test();

      expect(() => container.read(provider), throwsA(_notBound(name)));
    });
  }

  test('the bound importer exists once the ledger is ready', () async {
    final container = _boundContainer();
    final subscription = container.listen(
      moneyManagerImporterProvider,
      (_, _) {},
    );
    expect(subscription.read(), isNull);

    await readyPhase(container);

    expect(subscription.read(), isA<MoneyManagerImporter>());
  });

  test('a retry through the bound controls replaces the ledger', () async {
    final container = _boundContainer();
    final subscription = container.listen(ledgerProvider, (_, _) {});
    await readyPhase(container);
    final first = subscription.read();

    await container.read(bootControlsProvider).retry();
    await readyPhase(container);

    expect(first, isNotNull);
    expect(subscription.read(), isNotNull);
    expect(subscription.read(), isNot(same(first)));
  });
}

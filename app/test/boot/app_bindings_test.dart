import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/boot/breakdown_preferences_provider.dart';
import 'package:spendwise/boot/chart_colours_provider.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/boot/ledger_reads.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/boot/provider_not_bound.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/import/import_file_picker_service.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:test_support/test_support.dart';

import '../support/boot_ready.dart';
import '../support/in_memory_ledger_store.dart';

final _bound = <String, (ProviderListenable<Object?>, Matcher)>{
  'appPhaseProvider': (appPhaseProvider, isA<Ready>()),
  'bootControlsProvider': (bootControlsProvider, isA<AppBootNotifier>()),
  'moneyManagerImporterProvider': (
    moneyManagerImporterProvider,
    isA<MoneyManagerImporter>(),
  ),
  'importFilePickerProvider': (
    importFilePickerProvider,
    isA<FileSelectorImportFilePicker>(),
  ),
  'ledgerProvider': (ledgerProvider, isA<Ledger>()),
  'ledgerReadsProvider': (ledgerReadsProvider, isA<Ledger>()),
  'entryCommandsProvider': (entryCommandsProvider, isA<LedgerCommands>()),
  'accountCommandsProvider': (accountCommandsProvider, isA<LedgerCommands>()),
  'categoryCommandsProvider': (categoryCommandsProvider, isA<LedgerCommands>()),
  'planCommandsProvider': (planCommandsProvider, isA<LedgerCommands>()),
  'budgetCommandsProvider': (budgetCommandsProvider, isA<LedgerCommands>()),
  'analysisQueriesProvider': (analysisQueriesProvider, isA<AnalysisQueries>()),
  'chartColoursProvider': (chartColoursProvider, isA<ChartColours>()),
  'breakdownPreferencesProvider': (
    breakdownPreferencesProvider,
    isA<BreakdownPreferences>(),
  ),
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
  final store = InMemoryLedgerStore(hasSeeded: true);
  return bootContainer(() => store);
}

void main() {
  for (final MapEntry(key: name, value: (provider, _)) in _bound.entries) {
    test('$name throws until it is bound', () {
      final container = ProviderContainer.test();

      expect(() => container.read(provider), throwsA(_notBound(name)));
    });
  }

  test('every provider can be read once the ledger is ready', () async {
    final container = _boundContainer();
    await readyPhase(container);

    for (final MapEntry(key: name, value: (provider, bound))
        in _bound.entries) {
      expect(container.read(provider), bound, reason: name);
    }
  });

  test('a retry gives ledger readers the new ledger', () async {
    final container = _boundContainer();
    final seen = <LedgerReads?>[];
    container.listen(ledgerReadsProvider, (_, next) => seen.add(next));
    final first = (await readyPhase(container)).ledger;
    await pumpEventQueue();

    await container.read(bootControlsProvider).retry();
    final second = (await readyPhase(container)).ledger;
    await pumpEventQueue();

    expect(second, isNot(same(first)));
    expect(container.read(ledgerReadsProvider), same(second));
    expect(container.read(ledgerProvider), same(second));
    expect(seen.last, same(second));
  });

  test('a ledger change reaches an analysis listener', () async {
    final container = _boundContainer();
    final ready = await readyPhase(container);
    final seen = <Object?>[];
    final subscription = container.listen(
      analysisQueriesProvider,
      (_, next) => seen.add(next),
    );
    final queries = subscription.read();
    await pumpEventQueue();
    seen.clear();

    ready.ledger.commands.addAccount(testAccount());

    expect(queries, isA<AnalysisQueries>());
    expect(seen, isNotEmpty);
    expect(seen.last, same(queries));
  });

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

  test('the scan strip setting names its missing binding', () {
    final container = ProviderContainer.test();

    final error = container.read(scanStripEnabledProvider).error;

    expect(
      error,
      isA<ProviderNotBound>().having(
        (e) => e.providerName,
        'providerName',
        'scanStripEnabledProvider',
      ),
    );
  });

  test('the bound scan strip setting loads its stored value', () async {
    SharedPreferences.setMockInitialValues({'scanStripEnabled': false});
    final container = _boundContainer();

    expect(await container.read(scanStripEnabledProvider.future), isFalse);
  });
}

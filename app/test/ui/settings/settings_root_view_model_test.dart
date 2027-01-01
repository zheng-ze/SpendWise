import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/display_preference_bindings.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/settings/import_error_text.dart';
import 'package:spendwise/ui/settings/settings_root_view_model.dart';
import 'package:test_support/test_support.dart';

import '../../support/step_recorder.dart';
import '../../support/xlsx_fixture.dart';

const _invalidCurrency = 'USD';
const _invalidRowMessage = 'Row 2: Currency "USD" isn\'t supported (only SGD)';
const _importedEntries = 2;
const _pickerFailure = 'picker failed';

class _FlushProbe {
  int calls = 0;
  bool shouldThrow = false;

  Future<void> flush() async {
    calls++;
    if (shouldThrow) throw Exception('disk full');
  }
}

class _ThrowingImport implements MoneyManagerImport {
  new(this.error);

  final Object error;

  @override
  Future<ImportOutcome> run(Uint8List bytes) =>
      Future<ImportOutcome>.error(error);
}

base class _DisposalObserver extends ProviderObserver {
  bool settingsDisposed = false;

  @override
  void didDisposeProvider(ProviderObserverContext context) {
    if (context.provider == settingsRootViewModelProvider) {
      settingsDisposed = true;
    }
  }
}

class _Harness {
  factory({
    Ledger? ledger,
    ImportBuildRunner runner = syncImportBuildRunner,
    bool importerAvailable = true,
    MoneyManagerImport? replacementImporter,
  }) {
    final seeded = ledger ?? _seededLedger();
    final flush = _FlushProbe();
    final importer = importerAvailable
        ? MoneyManagerImporter(
            ledger: seeded,
            flush: flush.flush,
            runner: runner,
          )
        : null;
    final disposals = _DisposalObserver();
    final container = ProviderContainer(
      observers: [disposals],
      overrides: [
        moneyManagerImporterProvider.overrideWithValue(
          replacementImporter ?? importer,
        ),
        ...displayPreferenceBindings,
      ],
    );
    addTearDown(container.dispose);
    return _Harness._(seeded, flush, container, disposals);
  }
  new _(this.ledger, this.flush, this.container, this.disposals) {
    subscription = container.listen(settingsRootViewModelProvider, (_, _) {});
    recorder = StepRecorder<SettingsStep>(notifier);
  }

  final Ledger ledger;
  final _FlushProbe flush;
  final ProviderContainer container;
  final _DisposalObserver disposals;
  late final StepRecorder<SettingsStep> recorder;
  late final ProviderSubscription<SettingsRootViewState> subscription;

  List<SettingsStep> get steps => recorder.steps;

  SettingsRootNotifier get notifier =>
      container.read(settingsRootViewModelProvider.notifier);
  SettingsRootViewState get state =>
      container.read(settingsRootViewModelProvider);

  Future<void> confirmFile(Uint8List bytes) async {
    notifier
      ..requestImport()
      ..applyPickedFile(bytes: bytes);
  }

  Future<void> importFile(Uint8List bytes) async {
    await confirmFile(bytes);
    await notifier.applyImportConfirmed(confirmed: true);
  }

  Future<bool> providerExists() async {
    await container.pump();
    return !disposals.settingsDisposed;
  }
}

Ledger _seededLedger() {
  final ledger = Ledger();
  final account = testAccount(name: 'Pre-import');
  final category = testCategory(name: 'Pre-import category');
  ledger.commands.addAccount(account);
  ledger.commands.addCategory(category);
  ledger.commands.addEntry(
    testEntry(sourceID: account.id, categoryID: category.id),
  );
  return ledger;
}

Uint8List _invalidFile() {
  return buildMoneyManagerXlsx(
    rows: [moneyManagerRow(currency: _invalidCurrency)],
  );
}

void _expectLedgerUnchanged(_Harness harness, int revision) {
  expect(harness.ledger.revision, revision);
  expect(harness.flush.calls, 0);
}

void main() {
  test('a state change emits no step', () {
    final harness = _Harness();

    harness.notifier.updateState(
      (current) => current.copyWith(importErrors: const ['x']),
    );

    expect(harness.steps, isEmpty);
  });

  test('emitting with no listener is ignored and a later one gets nothing', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(settingsRootViewModelProvider.notifier);

    expect(notifier.requestCategories, returnsNormally);

    final recorder = StepRecorder<SettingsStep>(notifier);
    addTearDown(recorder.close);
    expect(recorder.steps, isEmpty);
  });

  test('requestImport emits ImportFileRequested and starts picking', () {
    final harness = _Harness();

    harness.notifier.requestImport();

    expect(harness.state.importStatus, ImportStatus.picking);
    expect(harness.steps, [isA<ImportFileRequested>()]);
  });

  test('a second requestImport while picking emits nothing', () {
    final harness = _Harness();
    harness.notifier.requestImport();

    harness.notifier.requestImport();

    expect(harness.state.importStatus, ImportStatus.picking);
    expect(harness.steps, hasLength(1));
  });

  test('a cancelled pick returns to idle without a step', () {
    final harness = _Harness();
    harness.notifier.requestImport();

    harness.notifier.applyPickedFile();

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.steps, [isA<ImportFileRequested>()]);
    expect(harness.state.importErrors, isEmpty);
  });

  test('picked bytes request the confirmation', () async {
    final harness = _Harness();

    await harness.confirmFile(buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.confirming);
    expect(harness.steps.last, isA<ImportConfirmationRequested>());
  });

  test('a picker error shows the open-failed message', () {
    final harness = _Harness();
    harness.notifier.requestImport();

    harness.notifier.applyPickedFile(pickerError: _pickerFailure);

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [importFileOpenFailedMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
  });

  test('declining the confirmation changes nothing', () async {
    final harness = _Harness();
    final revision = harness.ledger.revision;
    await harness.confirmFile(buildMoneyManagerXlsx());

    await harness.notifier.applyImportConfirmed(confirmed: false);

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, isEmpty);
    _expectLedgerUnchanged(harness, revision);
  });

  test('confirming replaces the ledger and ends succeeded', () async {
    final harness = _Harness();

    await harness.importFile(buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.succeeded);
    expect(harness.state.importErrors, isEmpty);
    expect(harness.ledger.state.entries, hasLength(_importedEntries));
    expect(harness.flush.calls, 1);
  });

  test('an invalid file shows row messages and keeps the ledger', () async {
    final harness = _Harness();
    final revision = harness.ledger.revision;

    await harness.importFile(_invalidFile());

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [_invalidRowMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
    _expectLedgerUnchanged(harness, revision);
  });

  test('a save failure shows its message', () async {
    final harness = _Harness();
    harness.flush.shouldThrow = true;

    await harness.importFile(buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [importSaveFailedMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
  });

  test('an importer that throws shows the unexpected message', () async {
    final harness = _Harness(
      replacementImporter: _ThrowingImport(StateError('boom')),
    );

    await expectLater(
      harness.importFile(buildMoneyManagerXlsx()),
      throwsStateError,
    );

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [importUnexpectedMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
  });

  test('an importer exception ends normally with the message', () async {
    final harness = _Harness(
      replacementImporter: _ThrowingImport(Exception('boom')),
    );

    await harness.importFile(buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [importUnexpectedMessage]);
  });

  test('a missing importer shows the unexpected message', () async {
    final harness = _Harness(importerAvailable: false);

    await harness.importFile(buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.state.importErrors, [importUnexpectedMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
  });

  test('the error outcome survives losing the only listener', () async {
    final gate = Completer<void>();
    final bytes = buildMoneyManagerXlsx();
    final harness = _Harness(
      runner: (bytes) async {
        await gate.future;
        return readAndBuildMoneyManagerLedger(bytes);
      },
    );
    harness.flush.shouldThrow = true;
    await harness.confirmFile(bytes);
    final running = harness.notifier.applyImportConfirmed(confirmed: true);
    expect(harness.state.importStatus, ImportStatus.running);

    harness.subscription.close();
    gate.complete();
    await running;

    expect(await harness.providerExists(), isTrue);
    expect(harness.state.importErrors, [importSaveFailedMessage]);
    expect(harness.steps.last, isA<ImportErrorsRequested>());
  });

  test('dismissing the errors releases the kept-alive provider', () async {
    final harness = _Harness();
    harness.flush.shouldThrow = true;
    await harness.importFile(buildMoneyManagerXlsx());
    harness.subscription.close();
    expect(await harness.providerExists(), isTrue);

    harness.notifier.dismissImportErrors();

    expect(await harness.providerExists(), isFalse);
  });

  test('dismissing the success releases the kept-alive provider', () async {
    final harness = _Harness();
    await harness.importFile(buildMoneyManagerXlsx());
    harness.subscription.close();
    expect(await harness.providerExists(), isTrue);

    harness.notifier.dismissImportSuccess();

    expect(await harness.providerExists(), isFalse);
  });

  test('dismissImportSuccess outside success is ignored', () {
    final harness = _Harness();
    harness.notifier.requestImport();

    harness.notifier.dismissImportSuccess();

    expect(harness.state.importStatus, ImportStatus.picking);
  });

  test('a pending confirmation survives losing the only listener', () async {
    final harness = _Harness();
    await harness.confirmFile(buildMoneyManagerXlsx());

    harness.subscription.close();

    expect(await harness.providerExists(), isTrue);
    await harness.notifier.applyImportConfirmed(confirmed: false);
    expect(await harness.providerExists(), isFalse);
  });

  test('dismissImportErrors clears errors from the picker path', () {
    final harness = _Harness();
    harness.notifier.requestImport();
    harness.notifier.applyPickedFile(pickerError: _pickerFailure);

    harness.notifier.dismissImportErrors();

    expect(harness.state.importErrors, isEmpty);
  });

  test('applyPickedFile after the container is disposed is a no-op', () {
    final harness = _Harness();
    final notifier = harness.notifier..requestImport();
    harness.subscription.close();
    harness.container.dispose();

    expect(
      () => notifier.applyPickedFile(bytes: buildMoneyManagerXlsx()),
      returnsNormally,
    );
  });

  test('applyPickedFile outside picking is ignored', () {
    final harness = _Harness();

    harness.notifier.applyPickedFile(bytes: buildMoneyManagerXlsx());

    expect(harness.state.importStatus, ImportStatus.idle);
    expect(harness.steps, isEmpty);
  });

  test('applyImportConfirmed outside confirming is ignored', () async {
    final harness = _Harness();
    final revision = harness.ledger.revision;

    await harness.notifier.applyImportConfirmed(confirmed: true);

    expect(harness.state.importStatus, ImportStatus.idle);
    _expectLedgerUnchanged(harness, revision);
  });

  test('setScanStripEnabled writes through to the preference', () async {
    SharedPreferences.setMockInitialValues({});
    final harness = _Harness();
    expect(harness.container.read(scanStripEnabledProvider), isTrue);

    await harness.notifier.setScanStripEnabled(value: false);

    expect(harness.container.read(scanStripEnabledProvider), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('scanStripEnabled'), isFalse);
  });
}

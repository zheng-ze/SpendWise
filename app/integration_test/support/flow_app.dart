import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/import_file_picker.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/boot/persistence_providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/main.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:test_support/test_support.dart';

import 'settle.dart';

const _databaseName = 'ledger.sqlite';
const _journalSuffixes = ['-journal', '-wal', '-shm'];
const _saveWindow = Duration(milliseconds: 300);
const _savePoll = Duration(milliseconds: 100);
const _saveChecks = 100;

class _FakeImportFilePicker implements ImportFilePicker {
  new(this.app);

  final FlowApp app;

  @override
  Future<Uint8List?> pick() async => app.importBytes;
}

class FlowApp {
  new(this._tester, this._root);

  static Future<FlowApp> create(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final root = await Directory.systemTemp.createTemp('spendwise_flow');
    addTearDown(() => root.delete(recursive: true));
    final app = FlowApp(tester, root);
    addTearDown(app.close);
    return app;
  }

  final WidgetTester _tester;
  final Directory _root;
  DateTime now = localDateTime(2026, 3, 15, 12);
  Uint8List? importBytes;
  int _generation = 0;
  ProviderContainer? _container;

  File get databaseFile {
    final directory = Directory('${_root.path}/$_generation')..createSync();
    return File('${directory.path}/$_databaseName');
  }

  ProviderContainer get _running => _container!;

  Ledger get ledger => _running.read(ledgerProvider)!;

  DisplayPreferences get displayPreferences =>
      _running.read(displayPreferencesProvider);

  Future<void> launch() async {
    final file = databaseFile;
    final preferences = await loadInitialDisplayPreferences();
    final created = _container = ProviderContainer(
      overrides: [
        initialDisplayPreferencesProvider.overrideWithValue(preferences),
        databaseConnectionProvider.overrideWith(
          (ref) async => NativeDatabase(file),
        ),
        clockProvider.overrideWithValue(() => now),
        ...appBindings(picker: _FakeImportFilePicker(this)),
      ],
    );
    final scope = UncontrolledProviderScope(
      container: created,
      child: const SpendWiseApp(),
    );
    await _tester.pumpWidget(scope);
    await _tester.settle();
  }

  Future<void> background() async {
    _tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await _tester.pump(_saveWindow);
    await _awaitSaved();
  }

  Future<void> _awaitSaved() async {
    final store = _running.read(storeProvider);
    if (store is! DriftLedgerStore) return;
    for (var i = 0; i < _saveChecks && store.pendingCount > 0; i++) {
      await _tester.pump(_savePoll);
    }
    expect(store.pendingCount, 0, reason: 'changes left unsaved');
  }

  Future<void> resume() async {
    _tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _tester.settle();
  }

  Future<void> advanceTo(DateTime date) async {
    now = date;
    await background();
    await resume();
  }

  Future<void> relaunch() async {
    await background();
    final saved = databaseFile;
    _generation++;
    _copy(saved, databaseFile);
    await close();
    await resume();
    await launch();
  }

  Future<void> verifyAcrossRelaunch(Future<void> Function() verify) async {
    await verify();
    await relaunch();
    await verify();
  }

  Future<void> close() async {
    final current = _container;
    if (current == null) return;
    _container = null;
    final database = current.read(ledgerDatabaseProvider);
    await _tester.pumpWidget(const SizedBox.shrink());
    current.dispose();
    await database.close();
  }

  void _copy(File from, File to) {
    from.copySync(to.path);
    for (final suffix in _journalSuffixes) {
      final journal = File('${from.path}$suffix');
      if (journal.existsSync()) journal.copySync('${to.path}$suffix');
    }
  }
}

extension FlowAppTester on FlowApp {
  WidgetTester get tester => _tester;
}

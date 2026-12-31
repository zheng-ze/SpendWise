import 'dart:async';
import 'dart:io';

import 'package:domain/domain.dart' show UpsertAccount;
import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/database/database_connection.dart';
import 'package:spendwise/persistence/database/database_connection_native.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:test_support/test_support.dart';

import '../support/persistence_ordering/virtual_clock.dart';

const _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const _databaseName = 'native-connection-test';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('spendwise-db-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, (call) async {
          expect(call.method, 'getApplicationDocumentsDirectory');
          return directory.path;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProviderChannel, null);
    await directory.delete(recursive: true);
  });

  test(
    'opens a native database in the application documents directory',
    () async {
      final database = LedgerDatabase(await openConnection(_databaseName));
      final result = await database.customSelect('SELECT 1').getSingle();

      expect(result.data.values.single, 1);
      expect(
        File('${directory.path}/$_databaseName.sqlite').existsSync(),
        isTrue,
      );
      await database.close();
    },
  );

  test(
    'opens the application database through its public connection API',
    () async {
      final database = LedgerDatabase(
        await openLedgerConnection(name: _databaseName),
      );
      final result = await database.customSelect('SELECT 1').getSingle();

      expect(result.data.values.single, 1);
      expect(
        File('${directory.path}/$_databaseName.sqlite').existsSync(),
        isTrue,
      );
      await database.close();
    },
  );

  test('an event loop task scheduled before a save starts runs only after the '
      'save is committed', () async {
    final database = LedgerDatabase(
      LazyDatabase(() => openLedgerConnection(name: _databaseName)),
    );
    addTearDown(database.close);
    final store = DriftLedgerStore(database, armTimer: VirtualClock().arm);
    await store.load();
    final order = <String>[];
    store.enqueue([UpsertAccount(testAccount(id: testId(1)))]);

    Timer.run(() => order.add('event loop task'));
    await store.flushNow();
    order.add('saved');
    await pumpEventQueue();

    expect(order, ['saved', 'event loop task']);
  });
}

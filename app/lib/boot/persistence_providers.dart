import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/app_logger.dart';
import 'package:spendwise/persistence/database/database_connection.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';
import 'package:spendwise/persistence/store/drift_ledger_store.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

final databaseConnectionProvider = Provider<Future<QueryExecutor>>((ref) {
  return openLedgerConnection();
});

final ledgerDatabaseProvider = Provider<LedgerDatabase>((ref) {
  final database = LedgerDatabase(
    LazyDatabase(() => ref.read(databaseConnectionProvider)),
  );
  final logger = ref.watch(appLoggerProvider);
  ref.onDispose(() => unawaited(_closeDatabase(database, logger)));
  return database;
});

Future<void> _closeDatabase(LedgerDatabase database, AppLogger logger) async {
  try {
    await database.close();
  } on Exception catch (error, stackTrace) {
    logger.error(
      'Ledger database close failed',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

final storeProvider = Provider<LedgerStore>((ref) {
  return DriftLedgerStore(ref.watch(ledgerDatabaseProvider));
});

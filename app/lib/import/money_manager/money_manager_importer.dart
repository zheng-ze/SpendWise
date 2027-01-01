import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:spendwise/boot/compute_runner.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/import/money_manager/money_manager_ledger_builder.dart';
import 'package:spendwise/import/money_manager/money_manager_records.dart';
import 'package:spendwise/import/xlsx/xlsx_reader.dart';
import 'package:spendwise/import/xlsx/xlsx_sheet.dart';
import 'package:spendwise/ledger/ledger.dart';

sealed class ImportBuildResult {
  const new();
}

final class ImportBuilt extends ImportBuildResult {
  const new(this.state);

  final LedgerState state;
}

final class ImportBuildRejected extends ImportBuildResult {
  const new(this.errors);

  final List<MoneyManagerImportError> errors;
}

typedef ImportBuildRunner = Future<ImportBuildResult> Function(Uint8List bytes);

Future<ImportBuildResult> syncImportBuildRunner(Uint8List bytes) async {
  return readAndBuildMoneyManagerLedger(bytes);
}

Future<ImportBuildResult> isolateImportBuildRunner(Uint8List bytes) {
  return runInIsolate(() => readAndBuildMoneyManagerLedger(bytes));
}

ImportBuildResult readAndBuildMoneyManagerLedger(Uint8List bytes) {
  final XlsxSheet sheet;
  try {
    sheet = const XlsxReader().read(bytes);
  } on XlsxReadFailure {
    return const ImportBuildRejected([UnreadableFile()]);
  }
  final parsed = parseMoneyManagerSheet(sheet);
  return switch (parsed) {
    MoneyManagerRecordsFailed(:final errors) => ImportBuildRejected(errors),
    MoneyManagerRecords(:final rows) => ImportBuilt(
      buildMoneyManagerLedger(rows),
    ),
  };
}

final class MoneyManagerImporter implements MoneyManagerImport {
  new({required this.ledger, required this.flush, ImportBuildRunner? runner})
    : _runner = runner ?? isolateImportBuildRunner;

  final Ledger ledger;
  final Future<void> Function() flush;
  final ImportBuildRunner _runner;

  @override
  Future<ImportOutcome> run(Uint8List bytes) {
    return ledger.runExclusive((replace) => _run(bytes, replace));
  }

  Future<ImportOutcome> _run(Uint8List bytes, LedgerReplace replace) async {
    final LedgerState imported;
    final LedgerState snapshot;
    try {
      final built = await _runner(bytes);
      switch (built) {
        case ImportBuildRejected(:final errors):
          return ImportRejected(errors);
        case ImportBuilt(:final state):
          imported = state;
      }
      snapshot = ledger.state.snapshot();
      replace(imported);
    } on Exception catch (_) {
      return const ImportFailedUnexpectedly();
    }
    final outcome = await _save(snapshot, replace);
    return outcome;
  }

  Future<ImportOutcome> _save(
    LedgerState snapshot,
    LedgerReplace replace,
  ) async {
    var saved = false;
    try {
      await flush();
      saved = true;
    } on Exception catch (_) {
      return const ImportSaveFailed();
    } finally {
      if (!saved) replace(snapshot);
    }
    return const ImportSucceeded();
  }
}

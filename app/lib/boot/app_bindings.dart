import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/boot/import_file_picker.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/import/import_file_picker_service.dart';
import 'package:spendwise/import/money_manager/money_manager_importer.dart';

List<Override> appBindings({
  ImportFilePicker picker = const FileSelectorImportFilePicker(),
}) {
  return [
    appPhaseProvider.overrideWith((ref) => ref.watch(appBootProvider)),
    bootControlsProvider.overrideWith(
      (ref) => ref.watch(appBootProvider.notifier),
    ),
    importFilePickerProvider.overrideWithValue(picker),
    moneyManagerImporterProvider.overrideWith((ref) {
      final ledger = ref.watch(ledgerProvider);
      final processor = ref.watch(persistenceProcessorProvider);
      if (ledger == null || processor == null) return null;
      return MoneyManagerImporter(ledger: ledger, flush: processor.flush);
    }),
  ];
}

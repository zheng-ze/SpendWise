import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/import_file_picker.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

final moneyManagerImporterProvider = Provider<MoneyManagerImport?>(
  (ref) => throw const ProviderNotBound('moneyManagerImporterProvider'),
);

final Provider<ImportFilePicker> importFilePickerProvider =
    Provider.autoDispose<ImportFilePicker>(
      (ref) => throw const ProviderNotBound('importFilePickerProvider'),
    );

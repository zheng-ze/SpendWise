import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/boot/money_manager_import.dart';
import 'package:spendwise/ui/common/base/keep_alive_hold.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/settings/import_error_text.dart';

sealed class SettingsStep;

class CategoriesRequested extends SettingsStep;

class RecycleBinRequested extends SettingsStep;

class ImportFileRequested extends SettingsStep;

class ImportConfirmationRequested extends SettingsStep;

class ImportErrorsRequested extends SettingsStep;

enum ImportStatus { idle, picking, confirming, running }

class SettingsRootViewState {
  const new({
    this.importStatus = ImportStatus.idle,
    this.importErrors = const [],
  });

  final ImportStatus importStatus;
  final List<String> importErrors;

  SettingsRootViewState copyWith({
    ImportStatus? importStatus,
    List<String>? importErrors,
  }) {
    return SettingsRootViewState(
      importStatus: importStatus ?? this.importStatus,
      importErrors: importErrors ?? this.importErrors,
    );
  }
}

abstract class SettingsRootViewModel {
  void requestCategories();
  void requestRecycleBin();
  void requestImport();
  void applyPickedFile({Uint8List? bytes, Object? pickerError});
  Future<void> applyImportConfirmed({required bool confirmed});
  void dismissImportErrors();
  Future<void> setScanStripEnabled({required bool value});
}

class SettingsRootNotifier extends Notifier<SettingsRootViewState>
    with StepEmitter<SettingsStep>
    implements SettingsRootViewModel {
  Uint8List? _pickedBytes;
  final _errorsKeepAlive = KeepAliveHold();

  @override
  SettingsRootViewState build() => const SettingsRootViewState();

  void updateState(
    SettingsRootViewState Function(SettingsRootViewState current) apply,
  ) => state = apply(state);

  @override
  Future<void> setScanStripEnabled({required bool value}) {
    final current = ref.read(displayPreferencesProvider);
    final next = current.copyWith(scanStripEnabled: value);
    return ref.read(displayPreferencesProvider.notifier).replace(next);
  }

  @override
  void requestCategories() => emitStep(CategoriesRequested());

  @override
  void requestRecycleBin() => emitStep(RecycleBinRequested());

  @override
  void requestImport() {
    if (state.importStatus != ImportStatus.idle) return;
    _setImportStatus(ImportStatus.picking);
    emitStep(ImportFileRequested());
  }

  @override
  void applyPickedFile({Uint8List? bytes, Object? pickerError}) {
    if (!ref.mounted) return;
    if (state.importStatus != ImportStatus.picking) return;
    if (pickerError != null) {
      _showImportErrors(const [importFileOpenFailedMessage]);
      return;
    }
    if (bytes == null) {
      _setImportStatus(ImportStatus.idle);
      return;
    }
    _pickedBytes = bytes;
    _setImportStatus(ImportStatus.confirming);
    emitStep(ImportConfirmationRequested());
  }

  @override
  Future<void> applyImportConfirmed({required bool confirmed}) async {
    if (state.importStatus != ImportStatus.confirming) return;
    final bytes = _pickedBytes;
    _pickedBytes = null;
    if (!confirmed || bytes == null) {
      _setImportStatus(ImportStatus.idle);
      return;
    }
    _errorsKeepAlive.acquire(ref);
    _setImportStatus(ImportStatus.running);
    final outcome = await _runImport(bytes);
    if (ref.mounted) _setImportStatus(ImportStatus.idle);
    final messages = importErrorMessages(outcome);
    if (messages.isEmpty) {
      _errorsKeepAlive.release();
      return;
    }
    _showImportErrors(messages);
  }

  @override
  void dismissImportErrors() {
    updateState((current) => current.copyWith(importErrors: const []));
    _errorsKeepAlive.release();
  }

  Future<ImportOutcome> _runImport(Uint8List bytes) async {
    final importer = ref.read(moneyManagerImporterProvider);
    if (importer == null) return const ImportFailedUnexpectedly();
    try {
      return await importer.run(bytes);
    } on Exception catch (_) {
      return const ImportFailedUnexpectedly();
    }
  }

  void _showImportErrors(List<String> messages) {
    updateState(
      (current) => current.copyWith(
        importStatus: ImportStatus.idle,
        importErrors: messages,
      ),
    );
    emitStep(ImportErrorsRequested());
  }

  void _setImportStatus(ImportStatus status) =>
      updateState((current) => current.copyWith(importStatus: status));
}

const String importFileOpenFailedMessage = "Couldn't open the file.";

final NotifierProvider<SettingsRootNotifier, SettingsRootViewState>
settingsRootViewModelProvider =
    NotifierProvider.autoDispose<SettingsRootNotifier, SettingsRootViewState>(
      SettingsRootNotifier.new,
    );

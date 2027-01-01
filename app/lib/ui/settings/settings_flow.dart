import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/feedback/destructive_confirmation.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/settings/import_errors_sheet.dart';
import 'package:spendwise/ui/settings/import_progress_dialog.dart';
import 'package:spendwise/ui/settings/settings_root_screen.dart';
import 'package:spendwise/ui/settings/settings_root_view_model.dart';
import 'package:spendwise/ui/settings/settings_routes.dart';

const _importConfirmationTitle = 'Replace all data?';
const _importConfirmationBody =
    'Importing deletes every account, pocket, entry, category, budget, plan '
    'and the recycle bin, then imports the Money Manager file. Display '
    "settings are kept. This can't be undone.";
const _importConfirmationLabel = 'Replace';

class SettingsFlow extends FlowBase<SettingsStep> {
  const new({super.key});

  @override
  ConsumerState<SettingsFlow> createState() => _SettingsFlowState();
}

class _SettingsFlowState extends FlowBaseState<SettingsStep, SettingsFlow> {
  @override
  StepSource<SettingsStep> get stepNotifier =>
      settingsRootViewModelProvider.notifier;

  @override
  void handleStepIn(BuildContext context, SettingsStep step) {
    switch (step) {
      case CategoriesRequested():
        unawaited(pushAppRoute(context, CategoryListRoute()));
      case RecycleBinRequested():
        unawaited(pushAppRoute(context, RecycleBinRoute()));
      case ImportFileRequested():
        unawaited(_pickImportFile());
      case ImportConfirmationRequested():
        unawaited(_confirmImport(context));
      case ImportErrorsRequested():
        unawaited(_showImportErrors(context));
    }
  }

  Future<void> _pickImportFile() async {
    final notifier = ref.read(settingsRootViewModelProvider.notifier);
    final picker = ref.read(importFilePickerProvider);
    Uint8List? bytes;
    try {
      bytes = await picker.pick();
    } on Exception catch (error) {
      notifier.applyPickedFile(pickerError: error);
      return;
    }
    notifier.applyPickedFile(bytes: bytes);
  }

  Future<void> _confirmImport(BuildContext context) async {
    final notifier = ref.read(settingsRootViewModelProvider.notifier);
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    final confirmed = await showDestructiveConfirmation(
      context,
      title: _importConfirmationTitle,
      body: _importConfirmationBody,
      confirmLabel: _importConfirmationLabel,
      awaitExit: false,
    );
    final running = notifier.applyImportConfirmed(confirmed: confirmed);
    if (confirmed && rootContext.mounted) {
      unawaited(showImportProgressDialog(rootContext));
    }
    await running;
  }

  Future<void> _showImportErrors(BuildContext context) async {
    final notifier = ref.read(settingsRootViewModelProvider.notifier);
    final messages = ref.read(settingsRootViewModelProvider).importErrors;
    await showImportErrorsSheet(context, messages: messages);
    notifier.dismissImportErrors();
  }

  @override
  Widget buildRoot(BuildContext context) => const SettingsScreen();
}

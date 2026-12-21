import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/base/step_listening_state.dart';
import 'package:spendwise/ui/common/feedback/error_section.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/sheets/sheet_alert.dart';
import 'package:spendwise/ui/shell/shell_sheet_presentation.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presentation_controller.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_step.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_chrome.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_form.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_step_handlers.dart';

const _loadAlert = SheetAlertData(
  message: "Couldn't load the entry form",
  severity: SheetAlertSeverity.error,
  actionLabel: loadErrorRetryLabel,
);

class EditEntryHost extends ConsumerStatefulWidget {
  const EditEntryHost({
    super.key,
    required this.entryId,
    required this.frame,
    required this.onDismiss,
  });

  final String entryId;

  final EntryFormFrame frame;

  final VoidCallback onDismiss;

  @override
  ConsumerState<EditEntryHost> createState() => _EditEntryHostState();
}

class _EditEntryHostState extends ConsumerState<EditEntryHost>
    with StepListeningState<EditEntryHost, EntryFormStep> {
  late final EditEntryPresentationController _controller;
  late final Object _token;
  final _pickerRoutes = <ModalRoute<dynamic>>[];
  bool _dismissScheduled = false;

  String get _entryId => widget.entryId;

  bool get _active => mounted && _controller.owns(_entryId, _token);

  @override
  void initState() {
    super.initState();
    ref.listenManual(editEntryPresentationControllerProvider, (_, _) {});
    _controller = ref.read(editEntryPresentationControllerProvider);
    _token = _controller.claim(_entryId);
  }

  @override
  void dispose() {
    _controller.release(_entryId, _token);
    final opened = List<ModalRoute<dynamic>>.of(_pickerRoutes);
    scheduleMicrotask(() => _removeActive(opened));
    super.dispose();
  }

  void _removeActive(List<ModalRoute<dynamic>> routes) {
    for (final route in routes) {
      final navigator = route.navigator;
      if (navigator == null || !navigator.mounted || !route.isActive) continue;
      navigator.removeRoute(route);
    }
  }

  @override
  StepSource<EntryFormStep> get stepNotifier =>
      entryFormViewModelProvider(_entryId).notifier;

  @override
  void handleStep(EntryFormStep step) {
    if (!_active) return;
    dispatchEntryFormStep(
      context,
      ref,
      _entryId,
      step,
      useRootNavigator: true,
      isCurrent: () => _active,
      sheetPresentation: shellSheetPresentation,
      onPickerRouteCreated: _pickerRoutes.add,
    );
  }

  void _scheduleDismiss() {
    if (_dismissScheduled) return;
    _dismissScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDismiss();
    });
  }

  void _retry() => ref.invalidate(entryFormViewModelProvider(_entryId));

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(entryFormViewModelProvider(_entryId));
    final loaded = async.isLoading || async.hasError ? null : async.value;
    if (loaded == null) {
      final failed = async.hasError && !async.isLoading;
      return NewEntryLoadingForm(
        frame: widget.frame,
        title: editEntryTitle,
        alert: failed ? _loadAlert : null,
        onAlertAction: failed ? _retry : null,
      );
    }
    if (loaded.dismissed || !loaded.isEditing) _scheduleDismiss();
    if (!loaded.isEditing) {
      return NewEntryLoadingForm(frame: widget.frame, title: editEntryTitle);
    }
    final saveError = loaded.error;
    final saveAlert = saveError == null
        ? null
        : SheetAlertData(
            message: entrySaveErrorMessage(saveError),
            severity: SheetAlertSeverity.error,
          );
    return NewEntryForm(
      formKey: _entryId,
      viewModel: ref.read(entryFormViewModelProvider(_entryId).notifier),
      state: loaded,
      display: ref.watch(entryFormDisplayProvider(_entryId)),
      frame: widget.frame,
      alert: saveAlert,
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/feedback/error_section.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/sheets/sheet_alert.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_chrome.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_form.dart';

const _loadErrorMessage = "Couldn't load the entry form";

class EntryForm extends ConsumerWidget {
  const new({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(entryFormViewModelProvider(null));
    final state = async.isLoading || async.hasError ? null : async.value;
    if (state == null) {
      final failed = async.hasError && !async.isLoading;
      const loadAlert = SheetAlertData(
        message: _loadErrorMessage,
        severity: SheetAlertSeverity.error,
        actionLabel: loadErrorRetryLabel,
      );
      return NewEntryLoadingForm(
        alert: failed ? loadAlert : null,
        onAlertAction: failed ? onRetry : null,
      );
    }
    final saveError = state.error;
    final saveAlert = saveError == null
        ? null
        : SheetAlertData(
            message: entrySaveErrorMessage(saveError),
            severity: SheetAlertSeverity.error,
          );
    return NewEntryForm(
      formKey: null,
      viewModel: ref.read(entryFormViewModelProvider(null).notifier),
      state: state,
      display: ref.watch(entryFormDisplayProvider(null)),
      alert: saveAlert,
    );
  }
}

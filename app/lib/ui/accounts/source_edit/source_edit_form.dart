import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/accounts/account_fields_card.dart';
import 'package:spendwise/ui/accounts/account_form_frame.dart';
import 'package:spendwise/ui/accounts/source_edit/source_edit_form_view_model.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/base/step_listening_state.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/form_sheet_load_states.dart';
import 'package:spendwise/ui/common/sheets/sheet_presentation.dart';

const _sourceTransfersInTitle = 'Transfers in count as expenses';
const _sourceTransfersInSubtitle =
    'When on, money transferred into this holder is treated as '
    'spending in analysis.';
const _sourceNetWorthTitle = 'Include in net worth';

const _loadingTitle = 'Edit Account';
const _loadErrorTitle = "Couldn't load this account";
const _accountTitle = 'Edit Account';
const _subpocketTitle = 'Edit Subpocket';
const _balanceHint = 'Balance';

const EdgeInsets _fieldContentPadding = EdgeInsets.zero;

Future<void> showSourceEditFormSheet({
  required BuildContext context,
  required String holderID,
}) {
  return showAppSheet<void>(
    context,
    presentation: sheetPresentationOf(context),
    presentationResolver: sheetPresentationOf,
    builder: (_) => SourceEditForm(holderID: holderID),
  );
}

class SourceEditForm extends ConsumerStatefulWidget {
  const new({required this.holderID, super.key});

  final String holderID;

  @override
  ConsumerState<SourceEditForm> createState() => _SourceEditFormState();
}

class _SourceEditFormState extends ConsumerState<SourceEditForm>
    with StepListeningState<SourceEditForm, SourceEditStep> {
  @override
  StepSource<SourceEditStep> get stepNotifier =>
      sourceEditFormViewModelProvider(widget.holderID).notifier;

  SourceEditFormViewModel get _viewModel =>
      ref.read(sourceEditFormViewModelProvider(widget.holderID).notifier);

  @override
  void handleStep(SourceEditStep step) {
    switch (step) {
      case SourceEditSaved():
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = sourceEditFormViewModelProvider(widget.holderID);

    return FormSheetAsyncHost(
      state: ref.watch(provider),
      title: _loadingTitle,
      loadErrorMessage: _loadErrorTitle,
      onRetry: () => ref.invalidate(provider),
      builder: (formState) =>
          _SourceEditFormBody(formState: formState, viewModel: _viewModel),
    );
  }
}

class _SourceEditFormBody extends StatelessWidget {
  const new({required this.formState, required this.viewModel});

  final SourceEditFormViewState formState;
  final SourceEditFormViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final title = formState.isAccount ? _accountTitle : _subpocketTitle;
    final transferSwitch = SwitchListTile(
      contentPadding: _fieldContentPadding,
      title: const Text(_sourceTransfersInTitle),
      subtitle: const Text(_sourceTransfersInSubtitle),
      value: formState.incomingTransfersAsExpenses,
      onChanged: (value) =>
          viewModel.setIncomingTransfersAsExpenses(value: value),
    );
    final netWorthSwitch = SwitchListTile(
      contentPadding: _fieldContentPadding,
      title: const Text(_sourceNetWorthTitle),
      value: formState.includeInNetWorth,
      onChanged: (value) => viewModel.setIncludeInNetWorth(value: value),
    );
    final fieldRows = AccountFieldsCard(
      fields: formState,
      actions: viewModel,
      balanceHint: _balanceHint,
      showsTypeFields: formState.isAccount,
      extras: [
        if (formState.showsTransferToggle) ...[
          const SizedBox(height: accountFieldGap),
          transferSwitch,
        ],
        if (formState.isAccount) netWorthSwitch,
      ],
    );

    return AccountFormFrame(
      title: title,
      error: formState.error,
      onSave: formState.canSave ? viewModel.save : null,
      children: [fieldRows],
    );
  }
}

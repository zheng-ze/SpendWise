import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/buttons/app_buttons.dart';
import 'package:spendwise/ui/common/feedback/confirmation_route.dart';
import 'package:spendwise/ui/common/feedback/dialog_card.dart';
import 'package:spendwise/ui/common/feedback/inline_spinner.dart';
import 'package:spendwise/ui/common/sheets/sheet_session.dart';
import 'package:spendwise/ui/settings/settings_root_view_model.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _importingTitle = 'Importing…';
const _completeTitle = 'Import complete';
const _okLabel = 'OK';
const _dialogPadding = EdgeInsets.all(16);
const _contentGap = 14.0;

Future<void> showImportProgressDialog(BuildContext context) {
  return showConfirmation<void>(
    context,
    blocking: true,
    builder: (_) => const _ImportProgressDialog(),
  );
}

class _ImportProgressDialog extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_ImportProgressDialog> createState() =>
      _ImportProgressDialogState();
}

class _ImportProgressDialogState extends ConsumerState<_ImportProgressDialog> {
  bool _succeeded = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      settingsRootViewModelProvider.select((state) => state.importStatus),
      (_, status) => _closeWhenOver(status),
      fireImmediately: true,
    );
  }

  void _closeWhenOver(ImportStatus status) {
    final open =
        status == ImportStatus.running || status == ImportStatus.succeeded;
    if (open) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _removeRoute())
      ..ensureVisualUpdate();
  }

  void _removeRoute() {
    if (mounted) dismissSheetRoute(ModalRoute.of(context));
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(
      settingsRootViewModelProvider.select((state) => state.importStatus),
    );
    if (status == ImportStatus.succeeded) _succeeded = true;
    final notifier = ref.read(settingsRootViewModelProvider.notifier);
    final title = Text(
      _succeeded ? _completeTitle : _importingTitle,
      textAlign: TextAlign.center,
      style: context.text.title.copyWith(
        color: context.colors.text,
        fontWeight: SpendWiseText.semibold,
      ),
    );
    final ok = PrimaryButton(
      label: _okLabel,
      onPressed: notifier.dismissImportSuccess,
    );
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: _contentGap,
      children: [
        if (!_succeeded) const InlineSpinner(),
        Semantics(namesRoute: true, liveRegion: true, child: title),
        if (_succeeded) ok,
      ],
    );
    final card = DialogCard(
      child: Padding(padding: _dialogPadding, child: column),
    );

    return Semantics(scopesRoute: true, explicitChildNodes: true, child: card);
  }
}

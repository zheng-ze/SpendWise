import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/feedback/destructive_confirmation.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_view_model.dart';

const _purgeDialogTitle = 'Delete permanently?';

Future<bool> confirmBinPurge(BuildContext context, BinRow row) {
  final purgeBody = switch (row.kind) {
    BinRowKind.entry =>
      '${row.name} leaves the bin for good and can no longer be restored.',
    BinRowKind.account || BinRowKind.pocket =>
      '${row.name} leaves the bin for good. Existing transactions keep '
          'the name but it can no longer be restored.',
    BinRowKind.category =>
      '${row.name} leaves the bin for good, along with its budget and '
          'recurring plans. Existing transactions keep the name but it can '
          'no longer be restored.',
  };
  return showDestructiveConfirmation(
    context,
    title: _purgeDialogTitle,
    body: purgeBody,
  );
}

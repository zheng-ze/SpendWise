import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_host.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presentation_controller.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_chrome.dart';
import 'package:spendwise/ui/transactions/history_entry_selection.dart';

EntryOpener editEntryOpener(WidgetRef ref) =>
    (context, entryId) =>
        unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));

Future<void> openEditEntry({
  required BuildContext context,
  required WidgetRef ref,
  required String entryId,
}) {
  final controller = ref.read(editEntryPresentationControllerProvider);
  final selection = ref.read(historyEntrySelectionProvider);
  if (selection == entryId) {
    ref.read(historyEntrySelectionProvider.notifier).clear();
  }
  return controller.open(
    context: context,
    entryId: entryId,
    buildHost: (onDismiss) => EditEntryHost(
      entryId: entryId,
      frame: EntryFormFrame.sheet,
      onDismiss: onDismiss,
    ),
  );
}

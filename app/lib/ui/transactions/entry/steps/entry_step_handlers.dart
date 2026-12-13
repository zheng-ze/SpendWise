import 'dart:async';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/category_picker.dart';
import 'package:spendwise/ui/common/pickers/date_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/ends_choice_sheet.dart';
import 'package:spendwise/ui/common/pickers/receipt_choice_sheet.dart';
import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/common/pickers/source_picker.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/transactions/document_crop/document_crop_screen.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart'
    show EntryFormKind;
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart'
    show ReceiptScanSource;
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

// MARK: - Constants
const _datePickerFirstYear = 2000;

const _datePickerLastYear = 2100;

// MARK: - Dispatch
void dispatchEntryFormStep(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  TransactionsStep step, {
  bool useRootNavigator = false,
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  void Function(AppSheetRoute<ReceiptChoice>)? onReceiptRouteCreated,
  PickerRouteCallback? onPickerRouteCreated,
}) {
  final form = ref.read(entryFormViewModelProvider(formKey).notifier);
  switch (step) {
    case PickSourceRequested():
      unawaited(
        _pickSource(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickDestinationRequested():
      unawaited(
        _pickDestination(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickCategoryRequested():
      unawaited(
        _pickCategory(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickRecurrenceRequested():
      unawaited(
        _pickRecurrence(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickDateRequested():
      unawaited(
        _pickDate(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickEndDateRequested():
      unawaited(
        _pickEndDate(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickEndsRequested():
      unawaited(
        _pickEnds(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onPickerRouteCreated,
        ),
      );
    case PickReceiptRequested():
      unawaited(
        _pickReceipt(
          context,
          ref,
          formKey,
          form,
          isCurrent: isCurrent,
          sheetPresentation: sheetPresentation,
          onRouteCreated: onReceiptRouteCreated,
        ),
      );
    case DocumentCropRequested(:final imageBytes):
      unawaited(
        _pushDocumentCrop(
          context,
          form,
          imageBytes,
          useRootNavigator: useRootNavigator,
          isCurrent: isCurrent,
        ),
      );
    case EntryFormRequested():
    case HistoryTrendsRequested():
      break;
  }
}

bool _isCurrent(bool Function()? isCurrent) => isCurrent?.call() ?? true;

// MARK: - Source Pickers
Future<void> _pickSource(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final ledger = ref.read(ledgerProvider);
  if (ledger == null) return;
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final outcome = await showSourcePickerSheet(
    context: context,
    sheetPresentation: sheetPresentation,
    title: formState?.kind == EntryFormKind.transfer ? 'From' : 'Account',
    state: ledger.state,
    selectedId: formState?.sourceId,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (outcome == null) return;
  form.applyPickedSource(_idFromOutcome(outcome));
}

Future<void> _pickDestination(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final ledger = ref.read(ledgerProvider);
  if (ledger == null) return;
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final outcome = await showSourcePickerSheet(
    context: context,
    sheetPresentation: sheetPresentation,
    title: 'To',
    state: ledger.state,
    selectedId: formState?.destinationId,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (outcome == null) return;
  form.applyPickedDestination(_idFromOutcome(outcome));
}

// MARK: - Category/Recurrence Pickers
Future<void> _pickCategory(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final ledger = ref.read(ledgerProvider);
  if (ledger == null) return;
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final categoryKind = formState?.kind == EntryFormKind.income
      ? CategoryKind.income
      : CategoryKind.expense;
  final outcome = await showCategoryPickerSheet(
    context: context,
    sheetPresentation: sheetPresentation,
    state: ledger.state,
    kind: categoryKind,
    selectedId: formState?.categoryId,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (outcome == null) return;
  form.applyPickedCategory(_idFromOutcome(outcome));
}

Future<void> _pickRecurrence(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final chosen = await showRecurrencePickerSheet(
    context: context,
    sheetPresentation: sheetPresentation,
    selected: formState?.recurrence,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  form.applyPickedRecurrence(chosen);
}

String _idFromOutcome(PickerOutcome outcome) => switch (outcome) {
  PickerChose(:final id) => id,
};

// MARK: - Date Pickers
Future<DateTime?> _chooseDate({
  required BuildContext context,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  required String title,
  required DateTime today,
  required DateTime initialDate,
  required DateTime firstDate,
  PickerRouteCallback? onRouteCreated,
}) {
  return showDatePickerSheet(
    context: context,
    presentation: sheetPresentation,
    title: title,
    today: today,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: DateTime.utc(_datePickerLastYear),
    onRouteCreated: onRouteCreated,
  );
}

Future<void> _pickDate(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final today = ref.read(todayProvider);
  final picked = await _chooseDate(
    context: context,
    sheetPresentation: sheetPresentation,
    title: 'Date',
    today: today,
    initialDate: formState?.date ?? today,
    firstDate: DateTime.utc(_datePickerFirstYear),
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (picked == null) return;
  form.applyPickedDate(startOfDayUtc(picked));
}

Future<void> _pickEndDate(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final today = ref.read(todayProvider);
  final picked = await _chooseDate(
    context: context,
    sheetPresentation: sheetPresentation,
    title: 'End date',
    today: today,
    initialDate: formState?.endDate ?? formState?.date ?? today,
    firstDate: formState?.date ?? DateTime.utc(_datePickerFirstYear),
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (picked == null) return;
  form.applyPickedEndDate(startOfDayUtc(picked));
}

Future<void> _pickEnds(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  PickerRouteCallback? onRouteCreated,
}) async {
  final provider = entryFormViewModelProvider(formKey);
  final formState = ref.read(provider).value;
  final addable =
      formState?.mode == EntryFormMode.newEntry &&
      formState?.recurrence != null;
  if (!addable || !_isCurrent(isCurrent)) return;
  if (!context.mounted) return;
  final choice = await showEndsChoiceSheet(
    context: context,
    presentation: sheetPresentation,
    hasEndDate: formState!.hasEndDate,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (ref.read(provider).value?.recurrence == null) return;
  switch (choice) {
    case null:
      return;
    case EndsChoice.never:
      form.setEndDateEnabled(false);
    case EndsChoice.chooseDate:
      await _pickEndDate(
        context,
        ref,
        formKey,
        form,
        isCurrent: isCurrent,
        sheetPresentation: sheetPresentation,
        onRouteCreated: onRouteCreated,
      );
  }
}

Future<void> _pickReceipt(
  BuildContext context,
  WidgetRef ref,
  String? formKey,
  EntryFormNotifier form, {
  bool Function()? isCurrent,
  required AppSheetPresentation Function(BuildContext) sheetPresentation,
  void Function(AppSheetRoute<ReceiptChoice>)? onRouteCreated,
}) async {
  final formState = ref.read(entryFormViewModelProvider(formKey)).value;
  final addable =
      formState?.mode == EntryFormMode.newEntry && formState?.scanning == false;
  if (!addable || !_isCurrent(isCurrent)) return;
  if (!context.mounted) return;
  final choice = await showReceiptChoiceSheet(
    context: context,
    presentation: sheetPresentation,
    onRouteCreated: onRouteCreated,
  );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  switch (choice) {
    case null:
      return;
    case ReceiptChoice.scan:
      form.requestScan(ReceiptScanSource.camera);
    case ReceiptChoice.photo:
      form.requestScan(ReceiptScanSource.gallery);
  }
}

// MARK: - Document Cropping
Future<void> _pushDocumentCrop(
  BuildContext context,
  EntryFormNotifier form,
  Uint8List imageBytes, {
  bool useRootNavigator = false,
  bool Function()? isCurrent,
}) async {
  final cropped = await Navigator.of(context, rootNavigator: useRootNavigator)
      .push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => DocumentCropScreen(imageBytes: imageBytes),
        ),
      );
  if (!context.mounted || !_isCurrent(isCurrent)) return;
  if (cropped == null) return;
  form.applyCroppedDocument(cropped);
}

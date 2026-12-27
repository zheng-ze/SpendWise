import 'dart:async';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_state.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_step.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_save.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_entry_coordinator.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

export 'package:spendwise/ui/transactions/entry/entry_form_state.dart';

abstract class EntryFormViewModel {
  void setKind(EntryFormKind kind);
  void setAmount(String raw);
  void setName(String raw);
  void setNote(String raw);
  void setIncludeInAnalysis({required bool value});
  void setEndDateEnabled({required bool value});
  void requestPickDate();
  void applyPickedDate(DateTime? date);
  void requestPickEndDate();
  void requestPickEnds();
  void requestPickReceipt();
  void applyPickedEndDate(DateTime? date);
  void requestPickSource();
  void applyPickedSource(String? id);
  void requestPickDestination();
  void applyPickedDestination(String? id);
  void requestPickCategory();
  void applyPickedCategory(String? id);
  void requestPickRecurrence();
  void applyPickedRecurrence(RecurrenceFrequency? frequency);
  Future<void> save();
  Future<void> delete();
  void requestDocumentCrop(Uint8List bytes);

  void prefillSource(String? id);
}

abstract class ReceiptScanController {
  void requestScan(ReceiptScanSource source, {Uint8List? preCapturedBytes});
  void applyCroppedDocument(Uint8List bytes);

  void clearScanStop();
}

class EntryFormNotifier extends AsyncNotifier<EntryFormViewState>
    with LedgerBackedNotifier<EntryFormViewState>, StepEmitter<EntryFormStep>
    implements EntryFormViewModel, ReceiptScanController {
  new(this.entryId);

  final String? entryId;

  ReceiptEntryCoordinator? _coordinator;
  bool Function()? _isAddCurrent;

  Entry? get _persisted =>
      entryId == null ? null : ledger.state.entries[entryId];

  void bindAddLifetime(bool Function() isCurrent) {
    if (!ref.mounted) return;
    _isAddCurrent = isCurrent;
  }

  bool get _addActive => _isAddCurrent?.call() ?? true;

  @override
  Future<EntryFormViewState> build() async {
    ref.watch(ledgerReadsProvider);
    final entry = _persisted;
    final today = startOfDayUtc(ref.watch(clockProvider)());
    _coordinator = ref.read<ReceiptEntryCoordinator>(
      receiptEntryCoordinatorProvider(entryId).notifier,
    );
    ref.listen(receiptEntryCoordinatorProvider(entryId), (_, next) {
      updateState(
        (current) => current.copyWith(
          scanning: next.scanning,
          scanStop: () => next.scanStop,
        ),
      );
    });
    return EntryFormViewState(draft: EntryDraft.forEntry(entry, today: today));
  }

  void _edit(EntryDraft Function(EntryDraft draft) change) =>
      updateState((current) {
        final draft = change(current.draft);
        if (identical(draft, current.draft)) return current;
        return current.copyWith(draft: draft);
      });

  @override
  void setKind(EntryFormKind kind) => _edit((draft) => draft.withKind(kind));

  @override
  void setAmount(String raw) => _edit((draft) => draft.withAmount(raw));

  @override
  void setName(String raw) => _edit((draft) => draft.withName(raw));

  @override
  void setNote(String raw) => _edit((draft) => draft.withNote(raw));

  @override
  void setIncludeInAnalysis({required bool value}) =>
      _edit((draft) => draft.withIncludeInAnalysis(value: value));

  @override
  void setEndDateEnabled({required bool value}) =>
      _edit((draft) => draft.withEndDateEnabled(value: value));

  @override
  void requestPickDate() => emitStep(PickDateRequested());

  @override
  void applyPickedDate(DateTime? date) {
    if (date == null) return;
    _edit((draft) => draft.withDate(date));
  }

  @override
  void requestPickEndDate() => emitStep(PickEndDateRequested());

  @override
  void requestPickEnds() => emitStep(PickEndsRequested());

  @override
  void requestPickReceipt() => emitStep(PickReceiptRequested());

  @override
  void applyPickedEndDate(DateTime? date) {
    if (date == null) return;
    _edit((draft) => draft.withEndDate(date));
  }

  @override
  void requestPickSource() => emitStep(PickSourceRequested());

  @override
  void applyPickedSource(String? id) => _edit((draft) => draft.withSource(id));

  @override
  void requestPickDestination() => emitStep(PickDestinationRequested());

  @override
  void applyPickedDestination(String? id) =>
      _edit((draft) => draft.withDestination(id));

  @override
  void requestPickCategory() {
    if (state.value?.draft.isSystemEntry ?? false) return;
    emitStep(PickCategoryRequested());
  }

  @override
  void applyPickedCategory(String? id) =>
      _edit((draft) => draft.withCategory(id));

  @override
  void requestPickRecurrence() => emitStep(PickRecurrenceRequested());

  @override
  void applyPickedRecurrence(RecurrenceFrequency? frequency) =>
      _edit((draft) => draft.withRecurrence(frequency));

  bool _saving = false;

  @override
  Future<void> save() async {
    final current = state.value;
    if (current == null ||
        !current.draft.canSave ||
        current.dismissed ||
        _saving ||
        !_addActive) {
      return;
    }
    _saving = true;
    try {
      updateState((next) => next.copyWith(error: () => null));
      await _persist(current);
    } finally {
      _saving = false;
    }
  }

  Future<void> _persist(EntryFormViewState current) async {
    final draft = current.draft;
    final entry = draft.toEntry();
    if (entry == null) return;

    final useCase = EntrySaveUseCase(
      entries: ref.read(entryCommandsProvider),
      plans: ref.read(planCommandsProvider),
    );
    try {
      useCase.run(
        entry: entry,
        isEditing: draft.isEditing,
        anchor: draft.date,
        today: ref.read(todayProvider),
        recurrence: draft.recurrence,
        endDate: draft.hasEndDate ? draft.endDate : null,
      );
      _dismiss();
    } on LedgerError catch (thrown) {
      updateState((c) => c.copyWith(error: () => thrown));
    }
  }

  void _dismiss() {
    updateState((c) => c.copyWith(dismissed: true));
    emitStep(EntryDismissRequested());
  }

  @override
  Future<void> delete() async {
    final current = state.value;
    final id = current?.draft.entryId;
    if (current == null ||
        id == null ||
        !current.draft.canDelete ||
        current.dismissed ||
        _saving) {
      return;
    }
    try {
      ref.read(entryCommandsProvider).archiveEntry(id);
      _dismiss();
    } on LedgerError catch (thrown) {
      updateState((c) => c.copyWith(error: () => thrown));
    }
  }

  @override
  void requestScan(ReceiptScanSource source, {Uint8List? preCapturedBytes}) {
    if (!_addActive) return;
    unawaited(
      _coordinator?.requestScan(
        source,
        preCapturedBytes: preCapturedBytes,
        onPrefill: _applyScanResult,
      ),
    );
  }

  @override
  void prefillSource(String? id) =>
      _edit((draft) => draft.withSourcePrefill(id));

  void _applyScanResult({
    required DateTime date,
    String? name,
    Decimal? amount,
  }) => _edit(
    (draft) => draft.withScanResult(date: date, name: name, amount: amount),
  );

  @override
  void requestDocumentCrop(Uint8List bytes) =>
      emitStep(DocumentCropRequested(bytes));

  @override
  void applyCroppedDocument(Uint8List bytes) {
    if (!_addActive) return;
    unawaited(
      _coordinator?.applyCroppedDocument(bytes, onPrefill: _applyScanResult),
    );
  }

  @override
  void clearScanStop() => _coordinator?.clearScanStop();
}

final AsyncNotifierProviderFamily<
  EntryFormNotifier,
  EntryFormViewState,
  String?
>
entryFormViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<EntryFormNotifier, EntryFormViewState, String?>(
      EntryFormNotifier.new,
      retry: (_, _) => null,
    );

const unavailableAccountLabel = 'Unavailable account';

const unavailableCategoryLabel = 'Unavailable category';

class EntryFormDisplay extends Equatable {
  const new({
    required this.sourceLabel,
    required this.destinationLabel,
    required this.categoryLabel,
    this.categorySymbol,
    this.categoryColorHex,
  });

  final String? sourceLabel;

  final String? destinationLabel;

  final String? categoryLabel;

  final String? categorySymbol;

  final String? categoryColorHex;

  @override
  List<Object?> get props => [
    sourceLabel,
    destinationLabel,
    categoryLabel,
    categorySymbol,
    categoryColorHex,
  ];
}

String? _sourceDisplayLabel(LedgerView? ledger, String? id) {
  if (id == null || ledger == null) return null;
  return ledger.sourceName(id) ?? unavailableAccountLabel;
}

EntryFormDisplay _categoryDisplay(LedgerView? ledger, String? id) {
  const empty = EntryFormDisplay(
    sourceLabel: null,
    destinationLabel: null,
    categoryLabel: null,
  );
  if (id == null || ledger == null) return empty;
  final category = ledger.categories[id];
  if (category == null) {
    return const EntryFormDisplay(
      sourceLabel: null,
      destinationLabel: null,
      categoryLabel: unavailableCategoryLabel,
    );
  }
  final parentID = category.parentID;
  final parent = parentID == null ? null : ledger.categories[parentID];
  final label = parent == null
      ? category.name
      : '${parent.name}/${category.name}';
  return EntryFormDisplay(
    sourceLabel: null,
    destinationLabel: null,
    categoryLabel: label,
    categorySymbol: category.symbol,
    categoryColorHex: category.colorHex,
  );
}

EntryFormDisplay projectEntryFormDisplay(
  EntryFormViewState? state,
  LedgerView? ledger,
) {
  final category = _categoryDisplay(ledger, state?.draft.categoryId);
  return EntryFormDisplay(
    sourceLabel: _sourceDisplayLabel(ledger, state?.draft.sourceId),
    destinationLabel: _sourceDisplayLabel(ledger, state?.draft.destinationId),
    categoryLabel: category.categoryLabel,
    categorySymbol: category.categorySymbol,
    categoryColorHex: category.categoryColorHex,
  );
}

final ProviderFamily<EntryFormDisplay, String?> entryFormDisplayProvider =
    Provider.autoDispose.family<EntryFormDisplay, String?>((ref, entryId) {
      final raw = ref.watch(entryFormViewModelProvider(entryId));
      final ledger = ref.watch(ledgerReadsProvider);
      if (ledger != null) {
        void onLedgerChanged() => ref.invalidateSelf();
        ledger.addListener(onLedgerChanged);
        ref.onDispose(() => ledger.removeListener(onLedgerChanged));
      }
      return projectEntryFormDisplay(raw.value, ledger?.state);
    });

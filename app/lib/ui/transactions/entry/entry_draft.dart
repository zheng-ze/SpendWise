import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/amount_parse.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart';

enum EntryProblem { amount, name, account, category, destination, sameAccount }

class EntryDraft extends Equatable {
  const new({
    required this.kind,
    required this.amountText,
    required this.nameText,
    required this.date,
    this.entryId,
    this.systemKind,
    this.noteText = '',
    this.sourceId,
    this.destinationId,
    this.categoryId,
    this.includeInAnalysis = true,
    this.recurrence,
    this.hasEndDate = false,
    this.endDate,
  });

  factory forEntry(Entry? entry, {required DateTime today}) {
    return EntryDraft(
      kind: entryFormKindOf(entry),
      amountText: entry == null ? '' : formatPlainAmount(entry.amount.abs()),
      nameText: entry?.name ?? '',
      noteText: entry?.note ?? '',
      date: entry?.date ?? today,
      sourceId: entry?.sourceID,
      destinationId: entry?.destinationID,
      categoryId: entry?.categoryID,
      includeInAnalysis: entry?.includeInAnalysis ?? true,
      systemKind: entry?.systemKind,
      entryId: entry?.id,
    );
  }

  final String? entryId;
  final SystemEntryKind? systemKind;
  final EntryFormKind kind;
  final String amountText;
  final String nameText;
  final String noteText;
  final DateTime date;
  final String? sourceId;
  final String? destinationId;
  final String? categoryId;
  final bool includeInAnalysis;
  final RecurrenceFrequency? recurrence;
  final bool hasEndDate;
  final DateTime? endDate;

  bool get isEditing => entryId != null;

  bool get isSystemEntry => systemKind != null;

  bool get canDelete => isEditing && !isSystemEntry;

  Decimal? get parsedAmount => parseAmountInput(amountText);

  bool get canSave => problems.isEmpty;

  Set<EntryProblem> get problems {
    final amount = parsedAmount;
    final transfer = kind == EntryFormKind.transfer;
    final needsCategory = !transfer && !isSystemEntry;
    final destination = destinationId;
    return {
      if (amount == null || amount == Decimal.zero) EntryProblem.amount,
      if (nameText.trim().isEmpty) EntryProblem.name,
      if (sourceId == null) EntryProblem.account,
      if (needsCategory && categoryId == null) EntryProblem.category,
      if (transfer && destination == null) EntryProblem.destination,
      if (transfer && destination != null && destination == sourceId)
        EntryProblem.sameAccount,
    };
  }

  Entry? toEntry() {
    final amount = parsedAmount;
    final source = sourceId;
    if (amount == null || source == null) return null;
    return signedEntryForSave(
      kind: kind,
      magnitude: amount.abs(),
      id: entryId,
      date: date,
      name: nameText.trim(),
      categoryId: categoryId,
      sourceId: source,
      destinationId: destinationId,
      includeInAnalysis: includeInAnalysis,
      note: noteText,
      systemKind: systemKind,
    );
  }

  bool canSelect(EntryFormKind kind) =>
      !isSystemEntry || kind != EntryFormKind.transfer;

  EntryDraft withKind(EntryFormKind kind) {
    if (kind == this.kind || !canSelect(kind)) return this;
    return _copyWith(
      kind: kind,
      categoryId: () => null,
      destinationId: kind == EntryFormKind.transfer ? null : () => null,
    );
  }

  EntryDraft withAmount(String raw) => _copyWith(amountText: raw);

  EntryDraft withName(String raw) =>
      isSystemEntry ? this : _copyWith(nameText: raw);

  EntryDraft withNote(String raw) => _copyWith(noteText: raw);

  EntryDraft withIncludeInAnalysis({required bool value}) =>
      isSystemEntry ? this : _copyWith(includeInAnalysis: value);

  EntryDraft withDate(DateTime picked) {
    final day = startOfDayUtc(picked);
    final end = endDate;
    final adjustedEnd = end != null && end.isBefore(day) ? day : end;
    return _copyWith(date: day, endDate: () => adjustedEnd);
  }

  EntryDraft withEndDate(DateTime picked) =>
      _copyWith(hasEndDate: true, endDate: () => startOfDayUtc(picked));

  EntryDraft withEndDateEnabled({required bool value}) => _copyWith(
    hasEndDate: value,
    endDate: !value || endDate != null ? null : () => date,
  );

  EntryDraft withRecurrence(RecurrenceFrequency? frequency) => _copyWith(
    recurrence: () => frequency,
    hasEndDate: frequency != null && hasEndDate,
    endDate: frequency == null ? () => null : null,
  );

  EntryDraft withSource(String? id) => _copyWith(sourceId: () => id);

  EntryDraft withDestination(String? id) =>
      isSystemEntry ? this : _copyWith(destinationId: () => id);

  EntryDraft withCategory(String? id) =>
      isSystemEntry ? this : _copyWith(categoryId: () => id);

  EntryDraft withSourcePrefill(String? id) {
    if (id == null || isEditing || sourceId != null) return this;
    return withSource(id);
  }

  EntryDraft withScanResult({
    required DateTime date,
    String? name,
    Decimal? amount,
  }) => _copyWith(
    nameText: name,
    amountText: amount == null ? null : formatPlainAmount(amount),
    date: startOfDayUtc(date),
  );

  EntryDraft _copyWith({
    EntryFormKind? kind,
    String? amountText,
    String? nameText,
    String? noteText,
    DateTime? date,
    String? Function()? sourceId,
    String? Function()? destinationId,
    String? Function()? categoryId,
    bool? includeInAnalysis,
    RecurrenceFrequency? Function()? recurrence,
    bool? hasEndDate,
    DateTime? Function()? endDate,
  }) {
    return EntryDraft(
      entryId: entryId,
      systemKind: systemKind,
      kind: kind ?? this.kind,
      amountText: amountText ?? this.amountText,
      nameText: nameText ?? this.nameText,
      noteText: noteText ?? this.noteText,
      date: date ?? this.date,
      sourceId: sourceId == null ? this.sourceId : sourceId(),
      destinationId: destinationId == null
          ? this.destinationId
          : destinationId(),
      categoryId: categoryId == null ? this.categoryId : categoryId(),
      includeInAnalysis: includeInAnalysis ?? this.includeInAnalysis,
      recurrence: recurrence == null ? this.recurrence : recurrence(),
      hasEndDate: hasEndDate ?? this.hasEndDate,
      endDate: endDate == null ? this.endDate : endDate(),
    );
  }

  @override
  List<Object?> get props => [
    entryId,
    systemKind,
    kind,
    amountText,
    nameText,
    noteText,
    date,
    sourceId,
    destinationId,
    categoryId,
    includeInAnalysis,
    recurrence,
    hasEndDate,
    endDate,
  ];
}

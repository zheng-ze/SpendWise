import 'package:domain/domain.dart';

// MARK: - EntryFormKind
enum EntryFormKind { expense, income, transfer }

// MARK: - Helpers
bool canSaveEntryForm({
  required Decimal? amount,
  required String name,
  required String? sourceId,
  required EntryFormKind kind,
  required String? destinationId,
  required String? categoryId,
  required bool isSystemEntry,
}) {
  if (amount == null || amount == Decimal.zero) return false;
  if (name.trim().isEmpty) return false;
  if (sourceId == null) return false;
  final needsCategory = kind != EntryFormKind.transfer && !isSystemEntry;
  if (needsCategory && categoryId == null) return false;

  if (kind == EntryFormKind.transfer) {
    if (destinationId == null) return false;
    if (destinationId == sourceId) return false;
  }

  return true;
}

Entry signedEntryForSave({
  required EntryFormKind kind,
  required Decimal magnitude,
  String? id,
  DateTime? date,
  required String name,
  String? categoryId,
  required String sourceId,
  String? destinationId,
  required bool includeInAnalysis,
  String? note,
  SystemEntryKind? systemKind,
}) {
  final amount = kind == EntryFormKind.expense ? -magnitude : magnitude;

  return Entry(
    id: id,
    date: date,
    amount: amount,
    name: name,
    categoryID: kind == EntryFormKind.transfer ? null : categoryId,
    sourceID: sourceId,
    destinationID: kind == EntryFormKind.transfer ? destinationId : null,
    includeInAnalysis: includeInAnalysis,
    note: note,
    systemKind: systemKind,
  );
}

EntryFormKind entryFormKindOf(Entry? entry) {
  if (entry == null) return EntryFormKind.expense;
  if (entry.isTransfer) return EntryFormKind.transfer;
  return entry.amount < Decimal.zero
      ? EntryFormKind.expense
      : EntryFormKind.income;
}

RecurringPlan recurringPlanForSave({
  required Entry entry,
  required RecurrenceFrequency frequency,
  required DateTime anchor,
  DateTime? endDate,
}) {
  final template = EntryTemplate(
    amount: entry.amount,
    name: entry.name,
    categoryID: entry.categoryID,
    sourceID: entry.sourceID,
    destinationID: entry.destinationID,
    includeInAnalysis: entry.includeInAnalysis,
    note: entry.note,
  );
  return RecurringPlan(
    template: template,
    frequency: frequency,
    anchor: anchor,
    endDate: endDate,
    lastResolvedDate: anchor.subtract(const Duration(days: 1)),
  );
}

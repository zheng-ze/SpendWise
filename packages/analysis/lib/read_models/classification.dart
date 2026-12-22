import 'dart:collection';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/synthetic_buckets.dart';
import 'package:domain/domain.dart';

List<AnalysisItem> analysisItems(LedgerView ledger) {
  final sourceIDs = ledger.moneySources.keys.toSet();
  return UnmodifiableListView([
    for (final entry in ledger.entries.values)
      ...classify(entry, sourceIDs, ledger),
  ]);
}

List<AnalysisItem> classify(
  Entry entry,
  Set<String> sourceIDs,
  LedgerView ledger,
) {
  if (!Accounting.applies(entry, sourceIDs) || !entry.includeInAnalysis) {
    return const [];
  }

  switch (entry.kind) {
    case EntryKind.transfer:
      return _transferItems(entry, ledger);
    case EntryKind.income:
    case EntryKind.expense:
      return _categorizedItems(entry, ledger);
  }
}

List<AnalysisItem> _transferItems(Entry entry, LedgerView ledger) {
  final destination = entry.destinationID;
  if (destination == null) return const [];

  final sources = ledger.moneySources;
  final destinationSource = sources[destination];
  final destinationType =
      destinationSource != null && destinationSource.incomingTransfersAsExpenses
      ? _destinationAccountType(destinationSource, ledger)
      : null;
  final sourceFlagged = sources[entry.sourceID]?.incomingTransfersAsExpenses;
  return [
    if (destinationType != null)
      AnalysisItem(
        bucketID: syntheticTransferExpenseBucketID(destinationType),
        amount: entry.amount,
        date: entry.date,
        kind: CategoryKind.expense,
      ),
    if (sourceFlagged ?? false)
      AnalysisItem(
        bucketID: null,
        amount: entry.amount,
        date: entry.date,
        kind: CategoryKind.income,
      ),
  ];
}

List<AnalysisItem> _categorizedItems(Entry entry, LedgerView ledger) {
  final String? bucketID;
  switch (Accounting.resolveCategory(entry, ledger)) {
    case Excluded():
      return const [];
    case Uncategorized():
      bucketID = null;
    case InCategory(:final id):
      bucketID = id;
  }

  final kind = entry.expectedCategoryKind;
  if (kind == null) return const [];

  return [
    AnalysisItem(
      bucketID: bucketID,
      amount: entry.amount.abs(),
      date: entry.date,
      kind: kind,
    ),
  ];
}

AccountType? _destinationAccountType(
  MoneySource destination,
  LedgerView ledger,
) {
  final account = destination.asAccount ?? ledger.owningAccount(destination.id);
  return account?.type;
}

String? mainBucketID(String? rawLeafID, LedgerView state) {
  final leafID = normalizedOptionalID(rawLeafID);
  if (leafID == null) return null;

  final category = state.categories[leafID];
  if (category == null) return leafID;

  return category.parentID ?? category.id;
}

Map<String?, Decimal> rollUp(List<AnalysisItem> items, LedgerView state) {
  final sums = <String?, Decimal>{};
  for (final item in items) {
    final bucketID = mainBucketID(item.bucketID, state);
    sums[bucketID] = (sums[bucketID] ?? Decimal.zero) + item.amount;
  }
  return UnmodifiableMapView(sums);
}

part of '../ledger_state.dart';

extension LedgerStateAttention on LedgerState {
  /// Items that need the owner's action, oldest entry first. Empty when nothing needs attention.
  List<AttentionItem> attentionItems() {
    final uncategorized = _entries.values.where(_needsCategory).toList()
      ..sort(_byDateThenID);

    return [
      for (final entry in uncategorized)
        EntryWithoutCategory(
          entryID: entry.id,
          name: entry.name,
          amount: entry.amount,
          date: entry.date,
        ),
    ];
  }

  bool _needsCategory(Entry entry) {
    if (entry.systemKind != null) return false;
    if (entry.isTransfer) return false;
    if (!entry.includeInAnalysis) return false;

    return Accounting.resolveCategory(entry, this) is Uncategorized;
  }

  static int _byDateThenID(Entry a, Entry b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }
}

part of 'drift_ledger_store.dart';

sealed class _IngestItem {}

final class _Barrier extends _IngestItem {
  final Completer<void> reached = Completer<void>();
}

final class _ChangeBatch extends _IngestItem {
  _ChangeBatch(this.changes);

  final List<LedgerChange> changes;
}

enum _RowKind { moneySources, categories, entries, plans, budgets }

typedef _RowKey = (_RowKind, String);

_RowKey _rowKey(LedgerChange change) {
  final kind = switch (change) {
    UpsertAccount() ||
    UpsertPocket() ||
    DeleteMoneySource() => _RowKind.moneySources,
    UpsertCategory() || DeleteCategory() => _RowKind.categories,
    UpsertEntry() || DeleteEntry() => _RowKind.entries,
    UpsertPlan() || DeletePlan() => _RowKind.plans,
    UpsertBudget() || DeleteBudget() => _RowKind.budgets,
  };
  return (kind, normalizedID(change.targetID));
}

List<LedgerChange> _coalesce(List<LedgerChange> pending) {
  final lastIndex = <_RowKey, int>{};
  for (var i = 0; i < pending.length; i++) {
    lastIndex[_rowKey(pending[i])] = i;
  }
  final kept = lastIndex.values.toList()..sort();
  return [for (final index in kept) pending[index]];
}

extension _DriftStoreWrites on DriftLedgerStore {
  Future<void> _apply(LedgerChange change) async {
    switch (change) {
      case UpsertAccount(:final account):
        await db
            .into(db.accounts)
            .insertOnConflictUpdate(accountToRow(account));
      case UpsertPocket(:final pocket):
        await db
            .into(db.subPockets)
            .insertOnConflictUpdate(pocketToRow(pocket));
      case UpsertCategory(:final category):
        final stored = await _categoryRow(category.id);
        await db
            .into(db.categories)
            .insertOnConflictUpdate(
              categoryUpsertRow(category, stored: stored),
            );
      case UpsertEntry(:final entry):
        await db
            .into(db.entries)
            .insertOnConflictUpdate(entryToRow(entry).toCompanion(false));
      case UpsertPlan(:final plan):
        final row = planToRow(plan).toCompanion(true);
        await db
            .into(db.plans)
            .insertOnConflictUpdate(
              row.copyWith(templateNote: Value(plan.template.note)),
            );
      case UpsertBudget(:final budget):
        await db.into(db.budgets).insertOnConflictUpdate(budgetToRow(budget));
      case DeleteMoneySource(:final id):
        await _deleteMoneySource(id);
      case DeleteCategory(:final id):
        await _delete(db.categories, db.categories.id, id);
      case DeleteEntry(:final id):
        await _delete(db.entries, db.entries.id, id);
      case DeletePlan(:final id):
        await _delete(db.plans, db.plans.id, id);
      case DeleteBudget(:final id):
        await _delete(db.budgets, db.budgets.id, id);
    }
  }

  Future<void> _writeSeedFlag() async {
    await db
        .into(db.storeMeta)
        .insertOnConflictUpdate(
          const rows.StoreMetaRow(id: 0, hasSeeded: true),
        );
  }

  Future<rows.Category?> _categoryRow(String id) => (db.select(
    db.categories,
  )..where((row) => row.id.equals(normalizedID(id)))).getSingleOrNull();

  Future<void> _deleteMoneySource(String id) => db.batch((batch) {
    final key = normalizedID(id);
    batch.deleteWhere(db.accounts, (row) => row.id.equals(key));
    batch.deleteWhere(db.subPockets, (row) => row.id.equals(key));
  });

  Future<void> _delete<T extends Table, D extends DataClass>(
    TableInfo<T, D> table,
    GeneratedColumn<String> idColumn,
    String id,
  ) async {
    await (db.delete(
      table,
    )..where((row) => idColumn.equals(normalizedID(id)))).go();
  }
}

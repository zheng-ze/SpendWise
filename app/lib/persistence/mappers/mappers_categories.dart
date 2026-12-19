part of 'mappers.dart';

// MARK: - Categories

TransactionCategory categoryFromRow(rows.Category row) => TransactionCategory(
  id: row.id,
  name: row.name,
  kind: CategoryKind.fromCode(row.kind),
  colorHex: row.colorHex,
  includeInAnalysis: row.includeInAnalysis,
  parentID: row.parentId,
  symbol: row.symbol,
  lifecycle: LifecycleState.fromCode(row.lifecycle),
);

rows.Category categoryToRow(TransactionCategory category) => rows.Category(
  lifecycle: category.lifecycle.code,
  id: category.id,
  name: category.name,
  kind: category.kind.code,
  colorHex: category.colorHex,
  includeInAnalysis: category.includeInAnalysis,
  parentId: category.parentID,
  symbol: category.symbol,
);

rows.Category categoryUpsertRow(
  TransactionCategory category, {
  required rows.Category? stored,
}) {
  final row = categoryToRow(category);
  return stored == null ? row : row.copyWith(parentId: Value(stored.parentId));
}

import 'package:domain/src/entries/category_resolution.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/entries/transaction_category.dart';

CategoryResolution resolveEntryCategory(
  Entry entry,
  Map<String, TransactionCategory> categories,
) {
  final categoryID = entry.categoryID;
  if (categoryID == null) return const Uncategorized();

  final category = categories[categoryID];
  if (category == null) return const Uncategorized();
  if (!category.includeInAnalysis) return const Excluded();

  final parentID = category.parentID;
  if (parentID != null && categories[parentID]?.includeInAnalysis == false) {
    return const Excluded();
  }

  return InCategory(categoryID);
}

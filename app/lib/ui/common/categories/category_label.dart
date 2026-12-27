import 'package:analysis/read_models/synthetic_buckets.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/analysis_bucket_name.dart';

const _uncategorizedSymbol = 'help_outline';
const _syntheticTransferSymbol = 'swap_horiz';

({String name, String symbolName, String? savedHex}) resolveCategoryLabel(
  String? bucketID,
  Map<String, TransactionCategory> categories,
) {
  final category = bucketID == null ? null : categories[bucketID];
  final synthetic =
      bucketID != null && syntheticTransferExpenseAccountType(bucketID) != null;
  return (
    name: category?.name ?? analysisBucketName(bucketID),
    symbolName:
        category?.symbol ??
        (synthetic ? _syntheticTransferSymbol : _uncategorizedSymbol),
    savedHex: category?.colorHex,
  );
}

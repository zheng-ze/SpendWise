import 'package:analysis/analysis_failure.dart';
import 'package:domain/domain.dart';

const _prefix = 'transfer-expense:';

String syntheticTransferExpenseBucketID(AccountType type) {
  if (!type.allowsTransfersAsExpense) {
    throw InvalidAnalysisInput(
      type,
      'type',
      'does not allow transfers as expense',
    );
  }
  return '$_prefix${type.code}';
}

AccountType? syntheticTransferExpenseAccountType(String bucketID) {
  if (!bucketID.startsWith(_prefix)) return null;

  final code = int.tryParse(bucketID.replaceFirst(_prefix, ''));
  for (final type in AccountType.values) {
    if (type.code == code && type.allowsTransfersAsExpense) return type;
  }
  return null;
}

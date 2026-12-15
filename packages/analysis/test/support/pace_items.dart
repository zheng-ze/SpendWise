import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:test_support/test_support.dart';

List<AnalysisItem> paceItems() {
  return [
    for (final row in paceRows())
      AnalysisItem(
        bucketID: paceCategoryIDs[row.categoryKey],
        amount: Decimal.parse(row.amount),
        date: row.date,
        kind: row.categoryKey == paceSalary
            ? CategoryKind.income
            : CategoryKind.expense,
      ),
  ];
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/id_selection.dart';
import 'package:spendwise/ui/money/money_segment.dart';

final NotifierProvider<IdSelectionNotifier, String?> selectedBudgetProvider =
    NotifierProvider.autoDispose<IdSelectionNotifier, String?>(
      IdSelectionNotifier.new,
    );

final NotifierProvider<IdSelectionNotifier, String?>
pendingBudgetSelectionProvider =
    NotifierProvider.autoDispose<IdSelectionNotifier, String?>(
      IdSelectionNotifier.new,
    );

void requestBudgetSelection({
  required String budgetID,
  required IdSelectionNotifier pending,
  required MoneySegmentNotifier moneySegment,
}) {
  pending.selectedId = budgetID;
  moneySegment.openAt(MoneySegment.budgets);
}

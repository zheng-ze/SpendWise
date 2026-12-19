import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

class BudgetsMonthChoiceNotifier extends ValueSelectionNotifier<DateTime?> {
  @override
  DateTime? initial() => null;
}

final budgetsMonthChoiceProvider =
    NotifierProvider.autoDispose<BudgetsMonthChoiceNotifier, DateTime?>(
      BudgetsMonthChoiceNotifier.new,
    );

final budgetsMonthProvider = Provider.autoDispose<DateTime>((ref) {
  final choice = ref.watch(budgetsMonthChoiceProvider);
  if (choice != null) return startOfMonthUtc(choice);
  return startOfMonthUtc(ref.watch(todayProvider));
});

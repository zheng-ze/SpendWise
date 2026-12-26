import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

class BudgetsMonthChoiceNotifier extends ValueSelectionNotifier<DateTime?> {
  @override
  DateTime? initial() => null;
}

final NotifierProvider<BudgetsMonthChoiceNotifier, DateTime?>
budgetsMonthChoiceProvider =
    NotifierProvider.autoDispose<BudgetsMonthChoiceNotifier, DateTime?>(
      BudgetsMonthChoiceNotifier.new,
    );

final Provider<DateTime> budgetsMonthProvider = Provider.autoDispose<DateTime>((
  ref,
) {
  final choice = ref.watch(budgetsMonthChoiceProvider);
  if (choice != null) return startOfMonthUtc(choice);
  return startOfMonthUtc(ref.watch(todayProvider));
});

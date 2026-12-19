import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/providers.dart';

class BudgetsMonthChoiceNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void choose(DateTime? month) => state = month;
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

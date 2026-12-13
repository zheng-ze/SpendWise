import 'package:domain/domain.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart';

class EntrySaveUseCase {
  const EntrySaveUseCase({required this.entries, required this.plans});

  final EntryCommands entries;
  final PlanCommands plans;

  void run({
    required Entry entry,
    required bool isEditing,
    required DateTime anchor,
    required DateTime today,
    RecurrenceFrequency? recurrence,
    DateTime? endDate,
  }) {
    if (isEditing) {
      entries.updateEntry(entry);
      return;
    }
    if (recurrence == null) {
      entries.addEntry(entry);
      return;
    }
    final plan = recurringPlanForSave(
      entry: entry,
      frequency: recurrence,
      anchor: anchor,
      endDate: endDate,
    );
    plans.addPlan(plan);
    plans.resolvePlans(today);
  }
}

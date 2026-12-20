part of 'mappers.dart';

RecurringPlan planFromRow(rows.Plan row) => RecurringPlan(
  id: row.id,
  template: EntryTemplate(
    amount: Decimal.parse(row.templateAmount),
    name: row.templateName,
    categoryID: row.templateCategoryId,
    sourceID: row.templateSourceId,
    destinationID: row.templateDestinationId,
    includeInAnalysis: row.templateIncludeInAnalysis,
    note: row.templateNote,
  ),
  frequency: RecurrenceFrequency.fromCode(row.frequency),
  anchor: dayFromMillis(row.anchor),
  endDate: switch (row.endDate) {
    final millis? => dayFromMillis(millis),
    null => null,
  },
  lastResolvedDate: dayFromMillis(row.lastResolvedDate),
);

rows.Plan planToRow(RecurringPlan plan) => rows.Plan(
  lifecycle: LifecycleState.active.code,
  id: plan.id,
  frequency: plan.frequency.code,
  anchor: millisFromDay(plan.anchor),
  endDate: switch (plan.endDate) {
    final end? => millisFromDay(end),
    null => null,
  },
  lastResolvedDate: millisFromDay(plan.lastResolvedDate),
  templateAmount: plan.template.amount.toString(),
  templateName: plan.template.name,
  templateCategoryId: plan.template.categoryID,
  templateSourceId: plan.template.sourceID,
  templateDestinationId: plan.template.destinationID,
  templateIncludeInAnalysis: plan.template.includeInAnalysis,
  templateNote: plan.template.note,
);

Budget budgetFromRow(rows.Budget row) => Budget(
  id: row.id,
  categoryID: row.categoryId,
  limit: Decimal.parse(row.limitAmount),
);

rows.Budget budgetToRow(Budget budget) => rows.Budget(
  lifecycle: LifecycleState.active.code,
  id: budget.id,
  categoryId: budget.categoryID,
  limitAmount: budget.limit.toString(),
);

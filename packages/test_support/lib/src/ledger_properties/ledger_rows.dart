import 'package:domain/domain.dart';
import 'package:test_support/src/ledger_properties/ledger_picks.dart';

extension LedgerRowIds on LedgerView {
  Iterable<String> get accountIds => moneySources.values
      .where((source) => source.asAccount != null)
      .map((source) => source.id);

  Iterable<String> get pocketIds => moneySources.values
      .where((source) => source.asPocket != null)
      .map((source) => source.id);
}

Account pickedAccount(LedgerPicks picks, String id) => Account(
  id: id,
  name: 'account ${picks.number(10)}',
  type: picks.of(AccountType.values),
  incomingTransfersAsExpenses: picks.chance(30),
  includeInNetWorth: picks.chance(80),
  statementDay: picks.chance(30) ? picks.number(40) : null,
  lifecycle: picks.lifecycle(),
);

SubPocket pickedPocket(LedgerPicks picks, String id) => SubPocket(
  id: id,
  name: 'pocket ${picks.number(10)}',
  incomingTransfersAsExpenses: picks.chance(30),
  lifecycle: picks.lifecycle(),
);

TransactionCategory pickedCategory(
  LedgerPicks picks,
  String id,
  LedgerView ledger,
) {
  final anyKind = picks.of(CategoryKind.values);
  final lockedKind = ledger.categories[id]?.kind ?? anyKind;
  final parents = ledger.categories.values
      .where(
        (category) =>
            picks.chance(5) ||
            category.id != id &&
                category.parentID == null &&
                category.kind == lockedKind,
      )
      .map((category) => category.id);
  final parentID = picks.optionalId(parents);
  final kind = picks.chance(10) ? picks.of(CategoryKind.values) : lockedKind;
  return TransactionCategory(
    id: id,
    name: 'category ${picks.number(10)}',
    kind: kind,
    colorHex: '#888888',
    includeInAnalysis: picks.chance(80),
    parentID: parentID,
    symbol: 'tag',
    lifecycle: picks.lifecycle(),
  );
}

String? _pickedCategoryID(
  LedgerPicks picks,
  LedgerView ledger,
  Decimal amount,
) {
  final matching = amount < Decimal.zero
      ? CategoryKind.expense
      : CategoryKind.income;
  final ids = ledger.categories.values
      .where((category) => picks.chance(5) || category.kind == matching)
      .map((category) => category.id);
  return picks.optionalId(ids);
}

({String sourceID, String? destinationID, String? categoryID}) _pickedRoute(
  LedgerPicks picks,
  LedgerView ledger,
  Decimal amount,
) {
  final sources = ledger.moneySources.keys;
  final destinationID = picks.chance(30) ? picks.existingId(sources) : null;
  final sourceID = picks.existingId(sources);
  final categoryID = destinationID != null && picks.chance(90)
      ? null
      : _pickedCategoryID(picks, ledger, amount);
  return (
    sourceID: sourceID,
    destinationID: destinationID,
    categoryID: categoryID,
  );
}

Entry pickedEntry(
  LedgerPicks picks,
  String id,
  LedgerView ledger, {
  SystemEntryKind? systemKind,
}) {
  final amount = picks.amount();
  final route = _pickedRoute(picks, ledger, amount);
  return Entry(
    id: id,
    date: picks.date(),
    amount: amount,
    name: 'entry ${picks.number(3)}',
    sourceID: route.sourceID,
    destinationID: route.destinationID,
    categoryID: route.categoryID,
    includeInAnalysis: picks.chance(80),
    systemKind: systemKind,
    lifecycle: picks.lifecycle(),
  );
}

RecurringPlan pickedPlan(LedgerPicks picks, String id, LedgerView ledger) {
  final amount = picks.amount();
  final route = _pickedRoute(picks, ledger, amount);
  final anchor = picks.date();
  return RecurringPlan(
    id: id,
    template: EntryTemplate(
      amount: amount,
      name: 'plan',
      sourceID: route.sourceID,
      destinationID: route.destinationID,
      categoryID: route.categoryID,
    ),
    frequency: picks.of(RecurrenceFrequency.values),
    anchor: anchor,
    endDate: picks.chance(30) ? addDays(anchor, picks.number(90) - 5) : null,
    lastResolvedDate: addDays(anchor, picks.number(20) - 10),
  );
}

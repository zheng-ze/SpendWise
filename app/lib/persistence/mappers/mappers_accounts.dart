part of 'mappers.dart';

// MARK: - Accounts

Account accountFromRow(rows.Account row) => Account(
  id: row.id,
  name: row.name,
  type: AccountType.fromCode(row.type),
  subPocketIDs: {
    for (final id in json.decode(row.subPocketIds) as List<dynamic>)
      id as String,
  },
  incomingTransfersAsExpenses: row.incomingTransfersAsExpenses,
  includeInNetWorth: row.includeInNetWorth,
  statementDay: row.statementDay,
  lifecycle: LifecycleState.fromCode(row.lifecycle),
);

rows.Account accountToRow(Account account) => rows.Account(
  lifecycle: account.lifecycle.code,
  id: account.id,
  name: account.name,
  type: account.type.code,
  subPocketIds: json.encode(account.subPocketIDs.toList()),
  incomingTransfersAsExpenses: account.incomingTransfersAsExpenses,
  includeInNetWorth: account.includeInNetWorth,
  statementDay: account.statementDay,
);

// MARK: - Pockets

SubPocket pocketFromRow(rows.SubPocket row) => SubPocket(
  id: row.id,
  name: row.name,
  incomingTransfersAsExpenses: row.incomingTransfersAsExpenses,
  lifecycle: LifecycleState.fromCode(row.lifecycle),
);

rows.SubPocket pocketToRow(SubPocket pocket) => rows.SubPocket(
  lifecycle: pocket.lifecycle.code,
  id: pocket.id,
  name: pocket.name,
  incomingTransfersAsExpenses: pocket.incomingTransfersAsExpenses,
);

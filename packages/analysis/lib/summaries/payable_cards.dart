import 'package:analysis/read_models/card_statement.dart';
import 'package:analysis/read_models/card_statement_computation.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class PayableCard extends Equatable {
  const PayableCard({
    required this.accountName,
    required this.statement,
    required this.daysToCut,
  });

  final String accountName;
  final CardStatement statement;
  final int daysToCut;

  @override
  List<Object?> get props => [accountName, statement, daysToCut];

  @override
  String toString() =>
      'PayableCard(accountName: $accountName, statement: $statement, '
      'daysToCut: $daysToCut)';
}

// MARK: - Queries

List<PayableCard> payableCards({
  required LedgerView ledger,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final cards = <PayableCard>[];
  for (final source in ledger.moneySources.values) {
    final account = source.asAccount;
    if (account == null) continue;
    final statement = cardStatement(
      ledger: ledger,
      accountID: account.id,
      today: day,
    );
    if (statement == null || statement.payable <= Decimal.zero) continue;
    cards.add(
      PayableCard(
        accountName: account.name,
        statement: statement,
        daysToCut: statement.nextCut.difference(day).inDays,
      ),
    );
  }
  cards.sort(_byCutThenNameThenID);
  return List.unmodifiable(cards);
}

// MARK: - Sorting

int _byCutThenNameThenID(PayableCard a, PayableCard b) {
  final byCut = a.statement.nextCut.compareTo(b.statement.nextCut);
  if (byCut != 0) return byCut;
  final byName = a.accountName.compareTo(b.accountName);
  if (byName != 0) return byName;
  return a.statement.accountID.compareTo(b.statement.accountID);
}

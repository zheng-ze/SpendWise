import 'package:analysis/analysis_query.dart';
import 'package:analysis/read_models/card_statement.dart';
import 'package:analysis/read_models/card_statement_computation.dart';
import 'package:domain/domain.dart';

class CardStatementQuery extends DatedLedgerQuery<CardStatement?> {
  CardStatementQuery({required String accountID})
    : accountID = normalizedID(accountID);

  final String accountID;

  @override
  CardStatement? evaluate(LedgerView ledger, DateTime today) {
    return cardStatement(ledger: ledger, accountID: accountID, today: today);
  }

  @override
  List<Object?> get props => [accountID];
}

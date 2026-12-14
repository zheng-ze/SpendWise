import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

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

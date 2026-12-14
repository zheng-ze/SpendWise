import 'package:analysis/analysis_query.dart';
import 'package:analysis/summaries/payable_cards.dart';
import 'package:domain/domain.dart';

class PayableCardsQuery extends DatedLedgerQuery<List<PayableCard>> {
  const PayableCardsQuery();

  @override
  List<PayableCard> evaluate(LedgerView ledger, DateTime today) {
    return payableCards(ledger: ledger, today: today);
  }
}

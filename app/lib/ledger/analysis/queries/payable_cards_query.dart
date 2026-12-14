import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/payable_cards.dart';

class PayableCardsQuery extends DatedLedgerQuery<List<PayableCard>> {
  const PayableCardsQuery();

  @override
  List<PayableCard> evaluate(LedgerView ledger, DateTime today) {
    return payableCards(ledger: ledger, today: today);
  }

  @override
  List<Object?> get props => [];
}

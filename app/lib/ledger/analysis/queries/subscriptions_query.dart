import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

class SubscriptionsQuery extends DatedLedgerQuery<Subscriptions> {
  const SubscriptionsQuery();

  @override
  Subscriptions evaluate(LedgerView ledger, DateTime today) {
    return subscriptions(ledger: ledger, today: today);
  }

  @override
  List<Object?> get props => [];
}

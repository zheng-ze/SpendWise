import 'package:analysis/analysis_query.dart';
import 'package:domain/domain.dart';

class SubscriptionsQuery extends DatedLedgerQuery<Subscriptions> {
  const SubscriptionsQuery();

  @override
  Subscriptions evaluate(LedgerView ledger, DateTime today) {
    return subscriptions(ledger: ledger, today: today);
  }
}

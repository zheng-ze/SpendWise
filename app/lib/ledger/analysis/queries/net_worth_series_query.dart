import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

class NetWorthSeriesQuery extends DatedLedgerQuery<NetWorthSeries> {
  const NetWorthSeriesQuery();

  @override
  NetWorthSeries evaluate(LedgerView ledger, DateTime today) {
    return netWorthSeries(ledger: ledger, today: today);
  }

  @override
  List<Object?> get props => [];
}

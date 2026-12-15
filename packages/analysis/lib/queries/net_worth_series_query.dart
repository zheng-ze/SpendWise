import 'package:analysis/analysis_query.dart';
import 'package:analysis/read_models/net_worth_series.dart';
import 'package:analysis/read_models/net_worth_series_computation.dart';
import 'package:domain/domain.dart';

class NetWorthSeriesQuery extends DatedLedgerQuery<NetWorthSeries> {
  const NetWorthSeriesQuery();

  @override
  NetWorthSeries evaluate(LedgerView ledger, DateTime today) {
    return netWorthSeries(ledger: ledger, today: today);
  }
}

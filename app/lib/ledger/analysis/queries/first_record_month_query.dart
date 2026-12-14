import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';

class FirstRecordMonthQuery extends LedgerQuery<DateTime?> {
  const FirstRecordMonthQuery();

  @override
  DateTime? evaluate(LedgerView ledger) => firstRecordMonth(ledger);

  @override
  List<Object?> get props => [];
}

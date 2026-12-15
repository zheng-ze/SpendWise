import 'package:analysis/analysis_query.dart';
import 'package:analysis/read_models/first_record_month.dart';
import 'package:domain/domain.dart';

class FirstRecordMonthQuery extends LedgerQuery<DateTime?> {
  const FirstRecordMonthQuery();

  @override
  DateTime? evaluate(LedgerView ledger) => firstRecordMonth(ledger);
}

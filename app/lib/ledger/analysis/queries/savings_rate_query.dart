import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/savings_rate.dart';

class SavingsRateQuery extends ItemsQuery<SavingsRate> {
  SavingsRateQuery({required DateTime endMonth})
    : endMonth = monthWindow(endMonth).start;

  final DateTime endMonth;

  @override
  SavingsRate evaluate(ItemsInput input) {
    return savingsRate(
      items: input.items,
      endMonth: endMonth,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endMonth];
}

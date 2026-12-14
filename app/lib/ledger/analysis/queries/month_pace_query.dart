import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/month_pace.dart';

class MonthPaceQuery extends ItemsQuery<MonthPace> {
  const MonthPaceQuery();

  @override
  MonthPace evaluate(ItemsInput input) {
    return monthPace(
      items: input.items,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [];
}

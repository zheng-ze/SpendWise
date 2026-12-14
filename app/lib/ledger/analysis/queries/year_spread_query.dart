import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';

class YearSpreadQuery extends ItemsQuery<YearSpread> {
  const YearSpreadQuery({required this.endYear, required this.kind});

  final int endYear;

  final CategoryKind kind;

  @override
  YearSpread evaluate(ItemsInput input) {
    rejectFuture(
      isFuture: isFuturePeriod(
        DateTime.utc(endYear),
        AnalysisPeriodMode.year,
        input.today,
      ),
      value: endYear,
      name: 'endYear',
      message: 'Year is in the future.',
    );
    return yearSpread(
      items: input.items,
      endYear: endYear,
      kind: kind,
      firstRecordMonth: input.firstRecord,
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endYear, kind];
}

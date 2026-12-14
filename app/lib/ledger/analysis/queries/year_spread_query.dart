import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/summaries/year_spread.dart';

class YearSpreadQuery extends ItemsQuery<YearSpread> {
  const YearSpreadQuery({required this.endYear, required this.kind});

  final int endYear;

  final CategoryKind kind;

  @override
  YearSpread evaluate(ItemsInput input) {
    if (endYear > startOfDayUtc(input.today).year) {
      throw ArgumentError.value(endYear, 'endYear', 'Year is in the future.');
    }
    return yearSpread(
      items: input.items,
      endYear: endYear,
      kind: kind,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [endYear, kind];
}

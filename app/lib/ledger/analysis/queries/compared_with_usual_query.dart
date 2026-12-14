import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/compared_with_usual.dart';

class ComparedWithUsualQuery extends ItemsQuery<ComparedWithUsual> {
  ComparedWithUsualQuery({required DateTime month, required this.kind})
    : month = monthWindow(month).start;

  final DateTime month;

  final CategoryKind kind;

  @override
  ComparedWithUsual evaluate(ItemsInput input) {
    return comparedWithUsual(
      items: input.items,
      selectedMonth: month,
      kind: kind,
      firstRecordMonth: firstRecordMonth(input.ledger),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [month, kind];
}

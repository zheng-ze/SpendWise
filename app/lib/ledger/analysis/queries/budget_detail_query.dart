import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/budgets/budget_detail.dart';

class BudgetDetailQuery extends ItemsQuery<BudgetDetail> {
  BudgetDetailQuery({
    required String budgetID,
    required DateTime displayedYear,
    required DateTime selectedMonth,
  }) : budgetID = normalizedID(budgetID),
       displayedYear = startOfDayUtc(displayedYear).year,
       selectedMonth = monthWindow(selectedMonth).start;

  final String budgetID;

  final int displayedYear;

  final DateTime selectedMonth;

  @override
  BudgetDetail evaluate(ItemsInput input) {
    return budgetDetail(
      state: input.ledger,
      items: input.items,
      budgetID: budgetID,
      displayedYear: displayedYear,
      selectedMonth: YearMonth(selectedMonth.year, selectedMonth.month),
      today: input.today,
    );
  }

  @override
  List<Object?> get props => [budgetID, displayedYear, selectedMonth];
}

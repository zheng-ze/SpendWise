import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';

class BudgetDetailRoute extends AppPageRoute<Object?> {
  new({required String budgetID, required EntryOpener onEntryOpened})
    : super(
        builder: (_) => BudgetDetailScreen(
          budgetID: budgetID,
          onEntryOpened: onEntryOpened,
        ),
      );
}

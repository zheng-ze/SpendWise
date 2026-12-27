import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_content.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

const _paneScrollPhysics = ClampingScrollPhysics();
const _editLabel = 'Edit';

typedef BudgetPaneHeader = ({String title, String subtitle});

final ProviderFamily<BudgetPaneHeader, String> budgetPaneHeaderProvider =
    Provider.autoDispose.family<BudgetPaneHeader, String>((ref, budgetID) {
      ref.watch(analysisQueriesProvider);
      final state = ref.watch(ledgerReadsProvider)?.state;
      final budget = state?.budgets[budgetID];
      final month = ref.watch(
        budgetDetailContextProvider(budgetID).select((c) => c.selectedMonth),
      );
      final title = budget == null || state == null
          ? ''
          : budgetTitle(budget, state);
      return (title: title, subtitle: formatMonthLabel(month));
    });

final Provider<ShellPane?> budgetPaneProvider =
    Provider.autoDispose<ShellPane?>((ref) {
      final budgetID = ref.watch(selectedBudgetProvider);
      final phone = ref.watch(shellLayoutModeProvider) == ShellLayoutMode.phone;
      if (budgetID == null || phone) return null;
      final header = ref.watch(budgetPaneHeaderProvider(budgetID));
      void requestEdit() => ref
          .read(budgetDetailViewModelProvider(budgetID).notifier)
          .requestEdit();
      final edit = TextButton.icon(
        onPressed: requestEdit,
        icon: const Icon(Icons.edit_outlined),
        label: const Text(_editLabel),
      );
      final detail = ShellDetail(
        id: budgetID,
        title: header.title,
        subtitle: header.subtitle,
        bodyBuilder: (_) => BudgetPaneBody(budgetID: budgetID),
        headerActions: [edit],
      );
      void close() => ref.read(selectedBudgetProvider.notifier).clear();
      return (detail: detail, close: close);
    }, dependencies: [shellLayoutModeProvider]);

class BudgetPaneBody extends ConsumerWidget {
  const new({required this.budgetID, super.key});

  final String budgetID;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewState = ref.watch(budgetDetailViewModelProvider(budgetID)).value;
    if (viewState == null) return const SizedBox.shrink();
    final viewModel = ref.read(
      budgetDetailViewModelProvider(budgetID).notifier,
    );
    final content = BudgetDetailContent(
      viewState: viewState,
      viewModel: viewModel,
    );
    return ListView(physics: _paneScrollPhysics, children: [content]);
  }
}

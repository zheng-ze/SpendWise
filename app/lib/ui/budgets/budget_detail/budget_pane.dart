import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_content.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/format/date_format.dart';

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

typedef BudgetPaneFactory = ClosablePane Function(EntryOpener onEntryOpened);

final Provider<BudgetPaneFactory?> budgetPaneProvider =
    Provider.autoDispose<BudgetPaneFactory?>((ref) {
      final budgetID = ref.watch(selectedBudgetProvider);
      final phone = ref.watch(layoutModeProvider) == LayoutMode.phone;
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
      void close() => ref.read(selectedBudgetProvider.notifier).clear();
      return (onEntryOpened) {
        final detail = PaneDetail(
          id: budgetID,
          title: header.title,
          subtitle: header.subtitle,
          bodyBuilder: (_) =>
              BudgetPaneBody(budgetID: budgetID, onEntryOpened: onEntryOpened),
          headerActions: [edit],
        );
        return (detail: detail, close: close);
      };
    }, dependencies: [layoutModeProvider]);

class BudgetPaneBody extends ConsumerWidget {
  const new({required this.budgetID, required this.onEntryOpened, super.key});

  final String budgetID;
  final EntryOpener onEntryOpened;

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
      onEntryOpened: onEntryOpened,
    );
    return ListView(physics: _paneScrollPhysics, children: [content]);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_content.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/navigation/page_header.dart';

const _editTooltip = 'Edit';

class BudgetDetailScreen extends ConsumerWidget {
  const new({required this.budgetID, required this.onEntryOpened, super.key});

  final String budgetID;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(budgetDetailViewModelProvider(budgetID));
    final ledger = ref.watch(ledgerReadsProvider);

    return asyncState.when(
      data: (viewState) => ledger == null
          ? const SizedBox.shrink()
          : _BudgetDetailPage(
              viewState: viewState,
              viewModel: ref.read(
                budgetDetailViewModelProvider(budgetID).notifier,
              ),
              onEntryOpened: onEntryOpened,
            ),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) =>
          Scaffold(body: Center(child: Text(error.toString()))),
    );
  }
}

class _BudgetDetailPage extends StatelessWidget {
  const new({
    required this.viewState,
    required this.viewModel,
    required this.onEntryOpened,
  });

  final BudgetDetailViewState viewState;
  final BudgetDetailViewModel viewModel;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context) {
    final content = BudgetDetailContent(
      viewState: viewState,
      viewModel: viewModel,
      onEntryOpened: onEntryOpened,
    );
    final edit = IconButton(
      icon: const Icon(Icons.edit_outlined),
      tooltip: _editTooltip,
      onPressed: viewModel.requestEdit,
    );
    final header = PageHeader(
      title: viewState.title,
      onBack: Navigator.of(context).maybePop,
      trailing: edit,
    );
    final scroller = ListView(
      physics: const ClampingScrollPhysics(),
      children: [content],
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            header,
            Expanded(child: scroller),
          ],
        ),
      ),
    );
  }
}

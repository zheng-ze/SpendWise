import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/navigation/page_header.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_sections.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_trend.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_view_model.dart';

const _pagePadding = EdgeInsetsDirectional.fromSTEB(14, 12, 14, 14);
const _sectionGap = 12.0;
const _statusPadding = EdgeInsets.all(24);
const _errorMessage = 'Could not load category details';

class CategoryDetailScreen extends ConsumerWidget {
  const new({
    required this.args,
    required this.onEntryOpened,
    super.key,
    this.onBackPressed,
  });

  final CategoryDetailArgs args;
  final EntryOpener onEntryOpened;
  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = categoryDetailViewModelProvider(args);
    final viewModel = ref.read(provider.notifier);
    final viewState = ref.watch(provider).asData?.value;
    final body = viewState?.body ?? const SectionLoading();
    final ledger = ref.watch(ledgerReadsProvider);
    final category = ledger?.state.categories[args.mainID];
    final title = body.valueOrNull?.title ?? category?.name ?? 'Uncategorized';
    final subtitle = viewState?.subtitle ?? '';
    final header = PageHeader(
      title: title,
      subtitle: subtitle,
      onBack: onBackPressed,
    );
    final content = switch (body) {
      SectionReady(:final value) when ledger != null =>
        _CategoryDetailReadyView(
          body: value,
          viewModel: viewModel,
          state: ledger.state,
          onDeleteEntry: ref.watch(entryCommandsProvider).deleteEntry,
          onEntryOpened: onEntryOpened,
        ),
      SectionFailed() => _CategoryDetailErrorView(onRetry: viewModel.retry),
      SectionReady() ||
      SectionLoading() => const Center(child: CircularProgressIndicator()),
    };
    final page = Column(
      children: [
        header,
        Expanded(child: content),
      ],
    );
    return Scaffold(body: SafeArea(child: page));
  }
}

class _CategoryDetailReadyView extends StatelessWidget {
  const new({
    required this.body,
    required this.viewModel,
    required this.state,
    required this.onDeleteEntry,
    required this.onEntryOpened,
  });

  final CategoryDetailReadyBody body;
  final CategoryDetailViewModel viewModel;
  final LedgerView state;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context) {
    final headline = CategoryDetailHeadline(
      amount: body.totals.scopeTotal,
      kind: body.amountKind,
    );
    final chips = CategoryDetailScopeChips(
      chips: body.chips,
      onSelect: viewModel.setScope,
    );
    final breakdown = CategoryDetailSubcategories(
      rows: body.breakdown,
      kind: body.amountKind,
      onSelect: viewModel.setScope,
    );
    final trend = body.trend;
    final slivers = <Widget>[
      SliverToBoxAdapter(child: headline),
      if (body.chips.isNotEmpty) SliverToBoxAdapter(child: chips),
      if (body.showSubcategories) SliverToBoxAdapter(child: breakdown),
      if (trend != null)
        const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
      if (trend != null)
        CategoryDetailTrend(
          trend: trend,
          viewModel: viewModel,
          onDeleteEntry: onDeleteEntry,
          onEntryOpened: onEntryOpened,
          state: state,
        ),
    ];
    final group = SliverMainAxisGroup(slivers: slivers);
    final padded = SliverPadding(padding: _pagePadding, sliver: group);
    return CustomScrollView(slivers: [padded]);
  }
}

class _CategoryDetailErrorView extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final content = LoadErrorView.box(message: _errorMessage, onRetry: onRetry);
    return Center(
      child: Padding(padding: _statusPadding, child: content),
    );
  }
}

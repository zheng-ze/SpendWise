import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/accounts/account_row.dart';
import 'package:spendwise/ui/accounts/account_sections.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_constants.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_tile.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_view_model.dart';
import 'package:spendwise/ui/common/feedback/async_value_view.dart';
import 'package:spendwise/ui/common/layout/open_split_layout.dart';
import 'package:spendwise/ui/common/lists/item_list_view.dart';
import 'package:spendwise/ui/common/lists/responsive_summary_card.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/account_type_format.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/strings/app_strings.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

bool accountsSplitComposition({
  required bool wideComposition,
  required bool tileShown,
}) => wideComposition && tileShown;

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(accountsViewModelProvider);
    final viewModel = ref.watch(accountsViewModelProvider.notifier);

    return AsyncValueView(
      value: asyncState,
      onRetry: () => ref.invalidate(accountsViewModelProvider),
      fullPage: true,
      data: (viewState) => Scaffold(
        body: SafeArea(
          child: _AccountsList(viewState: viewState, viewModel: viewModel),
        ),
      ),
    );
  }
}

class _AccountsList extends ConsumerWidget {
  const _AccountsList({required this.viewState, required this.viewModel});

  final AccountsViewState viewState;
  final AccountsViewModel viewModel;

  static const _listPadding = EdgeInsets.all(14);
  static const _splitListPadding = EdgeInsetsDirectional.fromSTEB(
    14,
    14,
    0,
    14,
  );
  static const _sectionGap = 10.0;
  static const _emptyTopPadding = 28.0;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netWorth = viewState.netWorth;
    final pane = ShellPaneScope.of(context);
    final wideComposition =
        pane.mode != ShellLayoutMode.phone && !pane.sheetPresented;
    final summary = ResponsiveSummaryCard(
      metrics: [
        SummaryMetric(
          label: 'Net worth',
          amount: netWorth.asset - netWorth.liability,
          emphasis: SummaryMetricEmphasis.primary,
        ),
        SummaryMetric(label: 'Assets', amount: netWorth.asset),
        SummaryMetric(
          label: 'Owed',
          amount: netWorth.liability,
          kind: AmountKind.expense,
        ),
      ],
      wideComposition: wideComposition,
    );
    final sections = [
      for (final section in viewState.sections)
        _AccountSection(
          section: section,
          expandedAccountID: viewState.expandedAccountId,
          viewModel: viewModel,
        ),
    ];
    final empty = viewState.sections.isEmpty
        ? Padding(
            padding: const EdgeInsets.only(top: _emptyTopPadding),
            child: Center(
              child: Text(
                accountsEmptyTitle,
                style: context.text.title.copyWith(
                  color: context.colors.subtext,
                ),
              ),
            ),
          )
        : null;

    final tileShown = ref.watch(
      netWorthTrendViewModelProvider.select((tile) => tile.value != null),
    );
    final split = accountsSplitComposition(
      wideComposition: wideComposition,
      tileShown: tileShown,
    );
    const inlineTile = NetWorthTrendSection(bottomGap: netWorthTrendInlineGap);
    final items = [
      summary,
      const SizedBox(height: _sectionGap),
      if (!split) inlineTile,
      ...sections,
      ?empty,
    ];
    final list = ItemListView(
      padding: split ? _splitListPadding : _listPadding,
      items: items,
    );
    if (!split) return list;
    return OpenSplitLayout(
      primary: list,
      secondary: const NetWorthTrendColumn(),
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection({
    required this.section,
    required this.expandedAccountID,
    required this.viewModel,
  });

  final AccountSection section;
  final String? expandedAccountID;
  final AccountsViewModel viewModel;

  static const _sectionBottomSpacing = 10.0;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final row in section.rows)
        _AccountSectionRow(
          row: row,
          expanded: expandedAccountID == row.id,
          viewModel: viewModel,
        ),
    ];
    final header = _SectionHeader(section: section);
    return Padding(
      padding: const EdgeInsets.only(bottom: _sectionBottomSpacing),
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tray.cornerRadius),
        ),
        child: Ink(
          decoration: Tray.decoration(context),
          child: Padding(
            padding: const EdgeInsets.all(Tray.contentPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [header, ...rows],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountSectionRow extends StatelessWidget {
  const _AccountSectionRow({
    required this.row,
    required this.expanded,
    required this.viewModel,
  });

  final AccountRow row;
  final bool expanded;
  final AccountsViewModel viewModel;

  @override
  Widget build(BuildContext context) => AccountRowTile(
    row: row,
    expanded: expanded,
    onToggleExpanded: row.pockets.isEmpty
        ? null
        : () => viewModel.toggleExpanded(row.id),
    onTap: () => viewModel.openAccount(row.id),
    onAccountDeleted: () => viewModel.deleteAccount(row.id),
    onAccountEdit: () => viewModel.requestSourceEdit(row.id),
    onOpenAccountAlone: () => viewModel.openAccountAlone(row.id),
    onOpenPocket: (pocket) => viewModel.openPocket(pocket.id),
    onPocketDeleted: (pocket) => viewModel.deletePocket(pocket.id),
    onPocketEdit: (pocket) => viewModel.requestSourceEdit(pocket.id),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section});

  final AccountSection section;

  static const _headerAmountGap = 8.0;
  static const _compactHeaderMaxWidth = 400.0;

  @override
  Widget build(BuildContext context) {
    final header = section.header;
    final trailing = switch (header) {
      SubtotalHeader(:final subtotal) => AmountText.formatted(
        text: formatMoney(subtotal, symbol: false),
        kind: amountKindOfSign(subtotal),
      ),
      CardHeader(:final payable, :final cycleAmount) => Wrap(
        spacing: _headerAmountGap,
        children: [
          AmountText.formatted(
            text: 'Payable ${formatMoney(payable, symbol: false)}',
            kind: AmountKind.expense,
          ),
          AmountText.formatted(
            text: 'Cycle ${formatMoney(cycleAmount, symbol: false)}',
            kind: AmountKind.transfer,
            color: context.colors.subtext,
          ),
        ],
      ),
    };
    final title = accountTypeLabel(section.type);
    return LayoutBuilder(
      builder: (context, constraints) => TrayHeader(
        title: title,
        trailing: trailing,
        stacked: constraints.maxWidth <= _compactHeaderMaxWidth,
      ),
    );
  }
}

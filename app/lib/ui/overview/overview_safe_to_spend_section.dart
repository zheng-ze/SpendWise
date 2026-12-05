import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_this_month_section.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _headlineVerticalPadding = 10.0;
const _headlineLabelGap = 10.0;
const _noteTopGap = 4.0;
const _linkGap = 20.0;

// MARK: - Tray

class OverviewSafeToSpendTray extends StatelessWidget {
  const OverviewSafeToSpendTray({
    super.key,
    required this.state,
    required this.onChooseAccounts,
    required this.onChangeAccounts,
    required this.onViewComingUp,
  });

  final OverviewSafeToSpend? state;
  final VoidCallback onChooseAccounts;
  final VoidCallback onChangeAccounts;
  final VoidCallback onViewComingUp;

  @override
  Widget build(BuildContext context) {
    final Widget content = switch (state) {
      null => const LoadingSkeleton(),
      OverviewSafeToSpendChoose() => OverviewSafeToSpendChooseContent(
        onChooseAccounts: onChooseAccounts,
      ),
      final OverviewSafeToSpendFigures figures =>
        OverviewSafeToSpendFiguresContent(
          figures: figures,
          onChangeAccounts: onChangeAccounts,
          onViewComingUp: onViewComingUp,
        ),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewSafeToSpendTitle, child: content),
    );
  }
}

// MARK: - Choose

class OverviewSafeToSpendChooseContent extends StatelessWidget {
  const OverviewSafeToSpendChooseContent({
    super.key,
    required this.onChooseAccounts,
  });

  final VoidCallback onChooseAccounts;

  @override
  Widget build(BuildContext context) {
    final link = OverviewLinkAction(
      label: overviewSafeToSpendChooseLink,
      onPressed: onChooseAccounts,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [link],
    );
  }
}

// MARK: - Figures

class OverviewSafeToSpendFiguresContent extends StatelessWidget {
  const OverviewSafeToSpendFiguresContent({
    super.key,
    required this.figures,
    required this.onChangeAccounts,
    required this.onViewComingUp,
  });

  final OverviewSafeToSpendFigures figures;
  final VoidCallback onChangeAccounts;
  final VoidCallback onViewComingUp;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spendable = ThisMonthFigureRow(
      label: overviewSafeToSpendSpendableLabel,
      value: figures.spendableBalance,
      color: colors.text,
    );
    final cardsOwed = ThisMonthFigureRow(
      label: overviewSafeToSpendCardsOwedLabel,
      value: figures.cardsOwed,
      color: colors.expense,
    );
    final plannedOutflows = ThisMonthFigureRow(
      label: overviewSafeToSpendPlannedOutflowsLabel,
      value: figures.plannedOutflows,
      color: colors.expense,
    );
    final comingUp = OverviewLinkAction(
      label: overviewSafeToSpendComingUpLink,
      onPressed: onViewComingUp,
    );
    final change = OverviewLinkAction(
      label: overviewSafeToSpendChangeLink,
      onPressed: onChangeAccounts,
    );
    final links = Wrap(spacing: _linkGap, children: [comingUp, change]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        spendable,
        cardsOwed,
        plannedOutflows,
        OverviewSafeToSpendHeadline(amount: figures.amount),
        const SizedBox(height: _noteTopGap),
        OverviewEmptyCopy(figures.note),
        links,
      ],
    );
  }
}

// MARK: - Headline

class OverviewSafeToSpendHeadline extends StatelessWidget {
  const OverviewSafeToSpendHeadline({super.key, required this.amount});

  final String amount;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final label = Text(
      overviewSafeToSpendTitle,
      style: text.body.copyWith(fontWeight: SpendWiseText.semibold),
    );
    final value = Text(
      amount,
      style: text.small.copyWith(fontWeight: SpendWiseText.semibold),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _headlineVerticalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: label),
          const SizedBox(width: _headlineLabelGap),
          value,
        ],
      ),
    );
  }
}

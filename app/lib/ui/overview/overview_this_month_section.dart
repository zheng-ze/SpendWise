import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Tray

class ThisMonthTray extends StatelessWidget {
  const ThisMonthTray({super.key, required this.month, required this.onRetry});

  final SectionState<OverviewThisMonth> month;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final content = switch (month) {
      SectionFailed() => OverviewLoadError(
        message: overviewThisMonthErrorTitle,
        onRetry: onRetry,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) => ThisMonthBody(month: value),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewThisMonthTitle, child: content),
    );
  }
}

// MARK: - Body

class ThisMonthBody extends StatelessWidget {
  const ThisMonthBody({super.key, required this.month});

  final OverviewThisMonth month;

  @override
  Widget build(BuildContext context) {
    final figures = month.figures;
    if (figures != null) {
      return ThisMonthFigures(caption: month.caption, figures: figures);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OverviewEmptyCopy(overviewThisMonthEmpty),
        ThisMonthCaption(month.caption),
      ],
    );
  }
}

// MARK: - Figures

class ThisMonthFigures extends StatelessWidget {
  const ThisMonthFigures({
    super.key,
    required this.caption,
    required this.figures,
  });

  final String caption;
  final OverviewMonthFigures figures;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spent = ThisMonthFigureRow(
      label: overviewThisMonthSpentLabel,
      value: figures.spent,
      color: colors.expense,
    );
    final income = ThisMonthFigureRow(
      label: overviewThisMonthIncomeLabel,
      value: figures.income,
      color: colors.income,
    );
    final net = ThisMonthFigureRow(
      label: overviewThisMonthNetLabel,
      value: figures.net,
      color: AmountStyle.of(context, kind: figures.netKind).color,
    );
    final range = ThisMonthCaption(caption);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [spent, income, net, range],
    );
  }
}

// MARK: - Caption

class ThisMonthCaption extends StatelessWidget {
  const ThisMonthCaption(this.text, {super.key});

  final String text;

  static const _topGap = 6.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _topGap),
    child: OverviewEmptyCopy(text),
  );
}

// MARK: - Figure Row

class ThisMonthFigureRow extends StatelessWidget {
  const ThisMonthFigureRow({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  static const _verticalPadding = 10.0;
  static const _labelGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final labelText = Text(
      label,
      style: context.text.body.copyWith(color: context.colors.subtext),
    );
    final valueText = Text(
      value,
      style: context.text.small.copyWith(color: color),
    );
    final divider = edgeSide(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
      decoration: BoxDecoration(border: Border(bottom: divider)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: labelText),
          const SizedBox(width: _labelGap),
          valueText,
        ],
      ),
    );
  }
}

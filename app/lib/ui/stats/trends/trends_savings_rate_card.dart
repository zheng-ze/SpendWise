import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/charts/month_bar_chart.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _headingText = 'Savings rate';
const _errorTitle = "Couldn't load Savings rate";
const _errorBody = 'Please try again.';
const _sectionGap = 12.0;
const _headlineChartGap = 12.0;
const _chartQualifierGap = 8.0;
const _sublabelGap = 2.0;

class TrendsSavingsRateCard extends StatelessWidget {
  const TrendsSavingsRateCard({
    super.key,
    required this.tile,
    required this.onRetry,
  });

  final SectionState<TrendsSavingsRate> tile;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final body = switch (tile) {
      SectionLoading() => const LoadingSkeleton(),
      SectionFailed() => LoadErrorView.box(
        title: _errorTitle,
        message: _errorBody,
        onRetry: onRetry,
      ),
      SectionReady(value: final content) => _ReadySavingsRate(savings: content),
    };
    return Padding(
      padding: const EdgeInsets.only(top: _sectionGap),
      child: body,
    );
  }
}

class _ReadySavingsRate extends StatelessWidget {
  const _ReadySavingsRate({required this.savings});

  final TrendsSavingsRate savings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final asideText = Text(
      savings.aside,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final heading = TrayHeader(title: _headingText, trailing: asideText);
    final emptyMessage = savings.emptyMessage;
    if (emptyMessage != null) {
      final empty = Text(
        emptyMessage,
        style: context.text.body.copyWith(color: colors.subtext),
      );
      return TrendsCard(children: [heading, empty]);
    }
    final qualifier = Text(
      savings.qualifier,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    return TrendsCard(
      children: [
        heading,
        _SavingsHeadline(savings: savings),
        const SizedBox(height: _headlineChartGap),
        _SavingsChart(savings: savings),
        const SizedBox(height: _chartQualifierGap),
        qualifier,
      ],
    );
  }
}

class _SavingsHeadline extends StatelessWidget {
  const _SavingsHeadline({required this.savings});

  final TrendsSavingsRate savings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = Text(
      savings.averageTitle,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
    );
    final sublabel = Text(
      savings.averageSublabel,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: _sublabelGap),
        sublabel,
      ],
    );
    final value = Text(
      savings.averageValue,
      maxLines: 1,
      softWrap: false,
      style: context.text.headline.copyWith(
        color: AmountStyle.of(context, kind: savings.averageKind).color,
      ),
    );
    final fittedValue = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: value,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: label),
        Flexible(child: fittedValue),
      ],
    );
  }
}

class _SavingsChart extends StatelessWidget {
  const _SavingsChart({required this.savings});

  final TrendsSavingsRate savings;

  @override
  Widget build(BuildContext context) {
    final columns = [
      for (final bar in savings.bars)
        MonthBarColumn(
          slot: MonthBarSlot(value: bar.value, status: bar.status),
          label: bar.label,
          semanticLabel: bar.semanticLabel,
        ),
    ];
    return MonthBarChart(
      columns: columns,
      selectedIndex: savings.selectedIndex,
      maxValue: savingsRateFullScale,
      marksIncomplete: true,
    );
  }
}

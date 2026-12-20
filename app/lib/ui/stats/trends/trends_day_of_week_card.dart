import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/charts/month_bar_chart.dart';
import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _headingText = 'Day-of-week pattern';
const _errorTitle = "Couldn't load Day-of-week pattern";
const _errorBody = 'Please try again.';
const _sectionGap = 12.0;
const _headlineChartGap = 12.0;
const _chartQualifierGap = 8.0;
const _sublabelGap = 2.0;

class TrendsDayOfWeekCard extends StatelessWidget {
  const TrendsDayOfWeekCard({
    super.key,
    required this.tile,
    required this.onRetry,
  });

  final SectionState<TrendsDayOfWeek> tile;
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
      SectionReady(value: final content) => _ReadyDayOfWeek(content: content),
    };
    return Padding(
      padding: const EdgeInsets.only(top: _sectionGap),
      child: body,
    );
  }
}

class _ReadyDayOfWeek extends StatelessWidget {
  const _ReadyDayOfWeek({required this.content});

  final TrendsDayOfWeek content;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final asideText = Text(
      content.aside,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final heading = TrayHeader(title: _headingText, trailing: asideText);
    final qualifier = Text(
      content.qualifier,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final emptyMessage = content.emptyMessage;
    final peak = content.peak;
    if (peak == null) {
      return TrendsCard(
        children: [
          heading,
          if (emptyMessage != null)
            Text(
              emptyMessage,
              style: context.text.body.copyWith(color: colors.subtext),
            ),
          const SizedBox(height: _chartQualifierGap),
          qualifier,
        ],
      );
    }
    return TrendsCard(
      children: [
        heading,
        _PeakHeadline(peak: peak),
        const SizedBox(height: _headlineChartGap),
        _WeekdayChart(content: content),
        const SizedBox(height: _chartQualifierGap),
        qualifier,
      ],
    );
  }
}

class _PeakHeadline extends StatelessWidget {
  const _PeakHeadline({required this.peak});

  final TrendsDayOfWeekPeak peak;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = Text(
      peak.title,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
    );
    final sublabel = Text(
      peak.sublabel,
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
    final amount = Text(
      peak.amount,
      maxLines: 1,
      softWrap: false,
      style: context.text.headline.copyWith(
        color: AmountStyle.of(context, kind: peak.amountKind).color,
      ),
    );
    final fittedAmount = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: amount,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: label),
        Flexible(child: fittedAmount),
      ],
    );
  }
}

class _WeekdayChart extends StatelessWidget {
  const _WeekdayChart({required this.content});

  final TrendsDayOfWeek content;

  @override
  Widget build(BuildContext context) {
    final columns = [
      for (final bar in content.bars)
        MonthBarColumn(
          slot: MonthBarSlot(value: bar.value, status: bar.status),
          label: bar.label,
          semanticLabel: bar.semanticLabel,
        ),
    ];
    return MonthBarChart(
      columns: columns,
      selectedIndex: content.selectedIndex,
    );
  }
}

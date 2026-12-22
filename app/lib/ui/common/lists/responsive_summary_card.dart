import 'package:decimal/decimal.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _summaryRadius = 14.0;
const _summaryHorizontalPadding = 12.0;
const _summaryVerticalPadding = 10.0;
const _summaryColumnGap = 6.0;
const _summaryStackGap = 4.0;
const _summaryLabelAmountGap = 2.0;
const _summaryFlexScale = 100.0;
const _summaryMetricCount = 3;

enum SummaryMetricEmphasis { primary, supporting }

@immutable
class SummaryMetric {
  const new({
    required this.label,
    required this.amount,
    this.kind,
    this.emphasis = SummaryMetricEmphasis.supporting,
  });

  final String label;
  final Decimal amount;
  final AmountKind? kind;
  final SummaryMetricEmphasis emphasis;
}

class ResponsiveSummaryCard extends StatelessWidget {
  const new({required this.metrics, required this.wideComposition, super.key})
    : assert(
        metrics.length == _summaryMetricCount,
        'The summary card needs exactly $_summaryMetricCount metrics.',
      );

  final List<SummaryMetric> metrics;
  final bool wideComposition;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: context.colors.surface,
      border: fullEdgeBorder(context.colors),
      borderRadius: BorderRadius.circular(_summaryRadius),
    );
    const padding = EdgeInsets.symmetric(
      horizontal: _summaryHorizontalPadding,
      vertical: _summaryVerticalPadding,
    );
    final metricViews = [
      for (final metric in metrics)
        _SummaryMetricView(metric: _summaryMetric(context, metric)),
    ];

    final layout = LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth =
            constraints.maxWidth -
            (_summaryHorizontalPadding * 2) -
            (edgeThickness * 2);
        final widths = metrics
            .map((metric) => _metricRequiredWidth(context, metric))
            .toList();
        final allFit = _rowFits(widths, availableWidth, gap: _summaryColumnGap);
        final supportingValuesFit = _rowFits(
          widths.skip(1).toList(),
          availableWidth,
          gap: _summaryColumnGap,
        );
        final content = _SummaryContent(
          metrics: metricViews,
          widths: widths,
          useWideRow: wideComposition && allFit,
          supportingValuesFit: supportingValuesFit,
        );
        return Container(
          decoration: decoration,
          padding: padding,
          child: content,
        );
      },
    );

    return layout;
  }
}

TextStyle _metricTextStyle(BuildContext context, bool primary) {
  if (!primary) {
    return context.text.body.copyWith(fontWeight: SpendWiseText.semibold);
  }
  return context.text.row;
}

typedef _SummaryMetricData = ({String label, String value, TextStyle style});

_SummaryMetricData _summaryMetric(BuildContext context, SummaryMetric metric) {
  final primary = metric.emphasis == SummaryMetricEmphasis.primary;
  final style = _metricTextStyle(context, primary).copyWith(
    color: AmountStyle.of(
      context,
      kind: metric.kind,
      signedValue: metric.amount,
    ).color,
  );
  return (
    label: metric.label,
    value: formatSignedMoney(metric.amount, kind: metric.kind),
    style: style,
  );
}

class _SummaryMetricView extends StatelessWidget {
  const new({required this.metric});

  final _SummaryMetricData metric;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      metric.label,
      style: context.text.caption.copyWith(color: context.colors.subtext),
    );
    final value = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Text(
        metric.value,
        maxLines: 1,
        softWrap: false,
        style: metric.style,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label,
        const SizedBox(height: _summaryLabelAmountGap),
        value,
      ],
    );
  }
}

List<Widget> _metricRow(List<_SummaryMetricView> metrics, List<double> widths) {
  return [
    for (var index = 0; index < metrics.length; index++) ...[
      if (index > 0) const SizedBox(width: _summaryColumnGap),
      Expanded(
        flex: (widths[index] * _summaryFlexScale).round(),
        child: metrics[index],
      ),
    ],
  ];
}

class _SummaryContent extends StatelessWidget {
  const new({
    required this.metrics,
    required this.widths,
    required this.useWideRow,
    required this.supportingValuesFit,
  });

  final List<_SummaryMetricView> metrics;
  final List<double> widths;
  final bool useWideRow;
  final bool supportingValuesFit;

  @override
  Widget build(BuildContext context) {
    if (useWideRow) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _metricRow(metrics, widths),
      );
    }
    if (!supportingValuesFit) {
      final children = <Widget>[];
      for (var index = 0; index < metrics.length; index++) {
        if (index > 0) children.add(const SizedBox(height: _summaryStackGap));
        children.add(metrics[index]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    final supportingMetrics = metrics.skip(1).toList();
    final supportingWidths = widths.skip(1).toList();
    final supportingRow = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: _metricRow(supportingMetrics, supportingWidths),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...metrics.take(1),
        const SizedBox(height: _summaryStackGap),
        supportingRow,
      ],
    );
  }
}

double _metricRequiredWidth(BuildContext context, SummaryMetric metric) {
  final primary = metric.emphasis == SummaryMetricEmphasis.primary;
  final style = _metricTextStyle(context, primary);
  final labelWidth = _textWidth(
    context,
    metric.label,
    context.text.caption.copyWith(color: context.colors.subtext),
  );
  final valueWidth = _textWidth(
    context,
    formatSignedMoney(metric.amount, kind: metric.kind),
    style,
  );
  return labelWidth > valueWidth ? labelWidth : valueWidth;
}

double _textWidth(BuildContext context, String value, TextStyle style) {
  final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
  final painter = TextPainter(
    text: TextSpan(text: value, style: effectiveStyle),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.width;
}

bool _rowFits(
  List<double> widths,
  double availableWidth, {
  required double gap,
}) {
  final requiredWidth =
      widths.fold<double>(0, (total, width) => total + width) +
      gap * (widths.length - 1);
  return requiredWidth <= availableWidth;
}

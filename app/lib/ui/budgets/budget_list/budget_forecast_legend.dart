import 'package:flutter/material.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class BudgetForecastLegend extends StatelessWidget {
  const BudgetForecastLegend({
    super.key,
    required this.showsForecast,
    required this.showsLimit,
  });

  final bool showsForecast;
  final bool showsLimit;

  static const _fillLabel = 'Fill: spent';
  static const _forecastLabel = 'Line: month-end forecast';
  static const _limitLabel = 'Line: budget limit';
  static const _fillSwatchWidth = 10.0;
  static const _fillSwatchHeight = 6.0;
  static const _fillSwatchRadius = 2.0;
  static const _lineSwatchWidth = 2.0;
  static const _lineSwatchHeight = 10.0;
  static const _limitSwatchHeight = 14.0;
  static const _swatchLabelGap = 4.0;
  static const _itemGap = 12.0;
  static const _runGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodySmall;
    final fillSwatch = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.action,
        borderRadius: BorderRadius.circular(_fillSwatchRadius),
      ),
      child: const SizedBox(width: _fillSwatchWidth, height: _fillSwatchHeight),
    );
    final forecastSwatch = SizedBox(
      width: _lineSwatchWidth,
      height: _lineSwatchHeight,
      child: ColoredBox(color: colors.text),
    );
    final limitSwatch = SizedBox(
      width: _lineSwatchWidth,
      height: _limitSwatchHeight,
      child: ColoredBox(color: colors.text),
    );
    final fillItem = _LegendItem(
      swatch: fillSwatch,
      label: _fillLabel,
      style: style,
      gap: _swatchLabelGap,
    );
    final forecastItem = _LegendItem(
      swatch: forecastSwatch,
      label: _forecastLabel,
      style: style,
      gap: _swatchLabelGap,
    );
    final limitItem = _LegendItem(
      swatch: limitSwatch,
      label: _limitLabel,
      style: style,
      gap: _swatchLabelGap,
    );
    final items = [
      fillItem,
      if (showsForecast) forecastItem,
      if (showsLimit) limitItem,
    ];
    return Wrap(
      spacing: _itemGap,
      runSpacing: _runGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.swatch,
    required this.label,
    required this.style,
    required this.gap,
  });

  final Widget swatch;
  final String label;
  final TextStyle? style;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        SizedBox(width: gap),
        Text(label, style: style),
      ],
    );
  }
}

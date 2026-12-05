import 'package:flutter/material.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class BudgetForecastLegend extends StatelessWidget {
  const BudgetForecastLegend({super.key});

  static const _fillLabel = 'Fill: spent';
  static const _lineLabel = 'Line: month-end forecast';
  static const _fillSwatchWidth = 10.0;
  static const _fillSwatchHeight = 6.0;
  static const _fillSwatchRadius = 2.0;
  static const _lineSwatchWidth = 2.0;
  static const _lineSwatchHeight = 10.0;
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
    final lineSwatch = SizedBox(
      width: _lineSwatchWidth,
      height: _lineSwatchHeight,
      child: ColoredBox(color: colors.text),
    );
    final fillItem = _LegendItem(
      swatch: fillSwatch,
      label: _fillLabel,
      style: style,
      gap: _swatchLabelGap,
    );
    final lineItem = _LegendItem(
      swatch: lineSwatch,
      label: _lineLabel,
      style: style,
      gap: _swatchLabelGap,
    );
    return Wrap(
      spacing: _itemGap,
      runSpacing: _runGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [fillItem, lineItem],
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

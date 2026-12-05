import 'package:flutter/material.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class BudgetForecastTrack extends StatelessWidget {
  const BudgetForecastTrack({
    super.key,
    required this.progress,
    required this.fillColor,
    required this.backgroundColor,
    required this.height,
    required this.radius,
    this.line,
  });

  final double progress;
  final Color fillColor;
  final Color backgroundColor;
  final double height;
  final double radius;
  final BudgetForecastLine? line;

  static const _lineWidth = 2.0;
  static const _minimum = 0.0;
  static const _maximum = 1.0;
  static const _alignmentScale = 2.0;
  static const _alignmentOrigin = 1.0;
  static const _lineCentre = 0.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bar = LinearProgressIndicator(
      value: progress.clamp(_minimum, _maximum),
      minHeight: height,
      borderRadius: BorderRadius.circular(radius),
      color: fillColor,
      backgroundColor: backgroundColor,
    );
    final forecastLine = line;
    if (forecastLine == null) return bar;
    final position = forecastLine.position.clamp(_minimum, _maximum);
    final lineAlignment = Alignment(
      position * _alignmentScale - _alignmentOrigin,
      _lineCentre,
    );
    final marker = SizedBox(
      width: _lineWidth,
      height: height,
      child: ColoredBox(
        color: forecastLine.over ? colors.expense : colors.text,
      ),
    );
    final overlay = Positioned.fill(
      child: Align(alignment: lineAlignment, child: marker),
    );
    return Stack(children: [bar, overlay]);
  }
}

class BudgetForecastChip extends StatelessWidget {
  const BudgetForecastChip({super.key, required this.text, required this.over});

  final String text;
  final bool over;

  static const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);
  static const _radius = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: over ? colors.expense : colors.subtext);
    final decoration = BoxDecoration(
      color: colors.tint,
      borderRadius: BorderRadius.circular(_radius),
    );
    return DecoratedBox(
      decoration: decoration,
      child: Padding(
        padding: _padding,
        child: Text(text, style: style),
      ),
    );
  }
}

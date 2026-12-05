import 'package:flutter/material.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class BudgetForecastTrack extends StatelessWidget {
  const BudgetForecastTrack({
    super.key,
    required this.marks,
    required this.fillColor,
    required this.backgroundColor,
    required this.height,
    required this.radius,
    this.forecastOver = false,
  });

  final BudgetTrackMarks marks;
  final Color fillColor;
  final Color backgroundColor;
  final double height;
  final double radius;
  final bool forecastOver;

  static const _forecastLineWidth = 2.0;
  static const _limitLineWidth = 2.0;
  static const _limitLineOverhang = 3.0;
  static const _limitLineOverhangSides = 2;
  static const _alignmentScale = 2.0;
  static const _alignmentOrigin = 1.0;
  static const _lineCentre = 0.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bar = LinearProgressIndicator(
      value: marks.fill,
      minHeight: height,
      borderRadius: BorderRadius.circular(radius),
      color: fillColor,
      backgroundColor: backgroundColor,
    );
    final forecastLine = marks.forecastLine;
    final limitLine = marks.limitLine;
    final overlays = [
      if (forecastLine != null)
        _TrackLine(
          position: forecastLine,
          width: _forecastLineWidth,
          height: height,
          color: forecastOver ? colors.expense : colors.text,
        ),
      if (limitLine != null)
        _TrackLine(
          position: limitLine,
          width: _limitLineWidth,
          height: height + _limitLineOverhang * _limitLineOverhangSides,
          color: colors.text,
        ),
    ];
    if (overlays.isEmpty) return bar;
    return Stack(clipBehavior: Clip.none, children: [bar, ...overlays]);
  }
}

class _TrackLine extends StatelessWidget {
  const _TrackLine({
    required this.position,
    required this.width,
    required this.height,
    required this.color,
  });

  final double position;
  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final alignment = Alignment(
      position * BudgetForecastTrack._alignmentScale -
          BudgetForecastTrack._alignmentOrigin,
      BudgetForecastTrack._lineCentre,
    );
    final marker = SizedBox(
      width: width,
      height: height,
      child: ColoredBox(color: color),
    );
    final positioned = Align(alignment: alignment, child: marker);
    return Positioned.fill(
      child: OverflowBox(maxHeight: height, child: positioned),
    );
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

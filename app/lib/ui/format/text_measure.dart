import 'package:material_ui/material_ui.dart';

const _maxLines = 1;

double historyTextWidth(BuildContext context, String value, TextStyle style) {
  final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
  final painter = TextPainter(
    text: TextSpan(text: value, style: effectiveStyle),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: _maxLines,
  )..layout();
  return painter.width;
}

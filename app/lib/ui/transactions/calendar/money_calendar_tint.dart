import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_colors.dart';
import 'package:spendwise/ui/transactions/calendar/money_calendar_cells.dart';

const lightSpendLevelOpacities = [0.0, 0.18, 0.34, 0.5, 0.66];
const darkSpendLevelOpacities = [0.0, 0.18, 0.34, 0.5, 0.68];
const _lightSurfaceLuminanceFloor = 0.5;
const minimumTextContrast = 4.5;
const _contrastOffset = 0.05;

Color spendTint(SpendWiseColors colors, int level) {
  if (level <= 0) return Colors.transparent;
  final index = level.clamp(0, spendIntensityLevels);
  final isLight =
      colors.surface.computeLuminance() > _lightSurfaceLuminanceFloor;
  final opacities = isLight
      ? lightSpendLevelOpacities
      : darkSpendLevelOpacities;
  return colors.action.withValues(alpha: opacities[index]);
}

double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = math.max(first, second);
  final darker = math.min(first, second);
  return (lighter + _contrastOffset) / (darker + _contrastOffset);
}

Color moneyCalendarTextColor({
  required SpendWiseColors colors,
  required int spendLevel,
  required Color semantic,
}) {
  if (spendLevel <= 0) {
    final passes =
        contrastRatio(semantic, colors.surface) >= minimumTextContrast;
    return passes ? semantic : colors.text;
  }
  final fill = Color.alphaBlend(spendTint(colors, spendLevel), colors.surface);
  final onText = contrastRatio(colors.text, fill);
  final onAction = contrastRatio(colors.onAction, fill);
  return onText >= onAction ? colors.text : colors.onAction;
}

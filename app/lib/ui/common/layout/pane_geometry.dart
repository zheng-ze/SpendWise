import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/navigation_metrics_constants.dart';
import 'package:spendwise/ui/theme/edge_border.dart';

const _columnDivisor = 2.0;
const _minimumExtent = 0.0;

typedef PaneGeometry = ({double splitOffset, Rect sheetBounds});

PaneGeometry resolvePaneGeometry({
  required LayoutMode mode,
  required Size windowSize,
  required EdgeInsets padding,
}) {
  final desktop = mode == LayoutMode.desktop;
  final contentLeft = desktop
      ? padding.left + desktopSidebarWidth + edgeThickness
      : padding.left;
  final contentRight = windowSize.width - padding.right;
  final midpoint = desktop
      ? contentLeft + (contentRight - contentLeft) / _columnDivisor
      : windowSize.width / _columnDivisor;
  final sheetRight = desktop ? contentRight : windowSize.width;
  final splitOffset = (midpoint - contentLeft).clamp(
    _minimumExtent,
    double.infinity,
  );
  final sheetWidth = (sheetRight - midpoint).clamp(
    _minimumExtent,
    double.infinity,
  );
  final height = (windowSize.height - padding.vertical).clamp(
    _minimumExtent,
    double.infinity,
  );
  return (
    splitOffset: splitOffset,
    sheetBounds: Rect.fromLTWH(midpoint, padding.top, sheetWidth, height),
  );
}

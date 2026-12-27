import 'package:spendwise/settings/overview_widget_kind.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';

int overviewColumnCount({
  required LayoutMode mode,
  required PagePresentation presentation,
  required double windowWidth,
  required double gridWidth,
}) {
  if (mode == LayoutMode.phone ||
      presentation == PagePresentation.singleColumn) {
    return overviewSingleColumnCount;
  }
  final isWideDesktop =
      mode == LayoutMode.open || windowWidth >= overviewDesktopWideWindowWidth;
  final desired = isWideDesktop
      ? overviewWideColumnCount
      : overviewDesktopColumnCount;
  final gaps = overviewTrayGap * (desired - 1);
  final columnWidth = (gridWidth - gaps) / desired;
  if (columnWidth < overviewMinimumColumnWidth) {
    return overviewSingleColumnCount;
  }
  return desired;
}

int overviewColumnSpan(OverviewWidgetKind kind) => overviewCardSpan;

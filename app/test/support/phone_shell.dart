import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';

const _unsplitOffset = 0.0;

Widget phoneShell(Widget child) => paneShell(child);

Widget paneShell(
  Widget child, {
  LayoutMode mode = LayoutMode.phone,
  double splitOffset = _unsplitOffset,
  bool sheetCovered = false,
}) => PaneScope(
  mode: mode,
  splitOffset: splitOffset,
  sheetPresented: sheetCovered,
  sheetCovered: sheetCovered,
  child: child,
);

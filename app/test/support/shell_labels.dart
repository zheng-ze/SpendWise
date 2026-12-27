import 'package:spendwise/ui/common/layout/layout_mode.dart';

String shellModeLabel(LayoutMode mode) => switch (mode) {
  LayoutMode.phone => 'phone',
  LayoutMode.open => 'open',
  LayoutMode.desktop => 'desktop',
};

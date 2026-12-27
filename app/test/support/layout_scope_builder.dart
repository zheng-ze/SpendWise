import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';

TransitionBuilder layoutScopeBuilder(LayoutMode mode) =>
    (_, child) =>
        LayoutModeScope(mode: mode, child: child ?? const SizedBox.shrink());

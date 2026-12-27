import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

class LayoutModeScope extends InheritedWidget {
  const new({required this.mode, required super.child, super.key});

  final LayoutMode mode;

  static LayoutMode? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LayoutModeScope>();
    return scope?.mode;
  }

  static LayoutMode? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LayoutModeScope>()?.mode;

  @override
  bool updateShouldNotify(LayoutModeScope oldWidget) => mode != oldWidget.mode;
}

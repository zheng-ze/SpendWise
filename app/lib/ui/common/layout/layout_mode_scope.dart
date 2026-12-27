import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

const _missingScopeMessage =
    'LayoutModeScope.of() was called with a context that has no '
    'LayoutModeScope ancestor.';

class LayoutModeScope extends InheritedWidget {
  const new({required this.mode, required super.child, super.key});

  final LayoutMode mode;

  static LayoutMode of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LayoutModeScope>();
    if (scope == null) throw FlutterError(_missingScopeMessage);
    return scope.mode;
  }

  static LayoutMode? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LayoutModeScope>();
    return scope?.mode;
  }

  @override
  bool updateShouldNotify(LayoutModeScope oldWidget) => mode != oldWidget.mode;
}

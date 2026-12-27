import 'package:flutter/widgets.dart';

class SheetNavigationScope extends InheritedWidget {
  const new({required this.navigation, required super.child, super.key});

  final Widget navigation;

  static Widget? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SheetNavigationScope>()
      ?.navigation;

  @override
  bool updateShouldNotify(SheetNavigationScope oldWidget) =>
      navigation != oldWidget.navigation;
}

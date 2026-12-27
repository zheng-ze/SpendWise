import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/window_binding.dart';
import 'package:spendwise/ui/common/sheets/sheet_navigation_scope.dart';
import 'package:spendwise/ui/shell/app_lifecycle_observer.dart';
import 'package:spendwise/ui/shell/sheet_rail_overlay.dart';

Widget buildShellAppContent(BuildContext context, Widget? child) {
  final content = SheetNavigationScope(
    navigation: const SheetRailOverlay(),
    child: child ?? const SizedBox.shrink(),
  );
  return AppLifecycleObserver(child: WindowBinding(child: content));
}

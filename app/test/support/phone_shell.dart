import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/layout/window_pane_scope.dart';

Widget phoneShell(Widget child) => PaneScope(
  mode: LayoutMode.phone,
  splitOffset: 0,
  sheetPresented: false,
  sheetCovered: false,
  child: child,
);

class WindowShell extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(top: false, bottom: false, child: child);
    return WindowPaneScope(child: Scaffold(body: body));
  }
}

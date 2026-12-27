import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/layout/window_pane_scope.dart';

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

class WindowShell extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(top: false, bottom: false, child: child);
    return WindowPaneScope(child: Scaffold(body: body));
  }
}

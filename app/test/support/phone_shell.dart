import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_geometry.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';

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

class WindowShell extends ConsumerWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(layoutModeProvider);
    final geometry = resolvePaneGeometry(
      mode: mode,
      windowSize: MediaQuery.sizeOf(context),
      padding: MediaQuery.paddingOf(context),
    );
    final route = ModalRoute.of(context);
    final covered = ref.watch(
      sheetOccupancyProvider.select((o) => o.isCovered(route)),
    );
    final presented = ref.watch(
      sheetOccupancyProvider.select((o) => o.hasSheets),
    );
    final scope = PaneScope(
      mode: mode,
      splitOffset: geometry.splitOffset,
      sheetPresented: presented,
      sheetCovered: covered,
      child: child,
    );
    final inset = SafeArea(top: false, bottom: false, child: scope);
    return Scaffold(body: inset);
  }
}

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_geometry.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';

class WindowPaneScope extends ConsumerWidget {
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
    final sheetCovered = ref.watch(
      sheetOccupancyProvider.select((o) => o.isCovered(route)),
    );
    final sheetPresented = ref.watch(
      sheetOccupancyProvider.select((o) => o.hasSheets),
    );
    return PaneScope(
      mode: mode,
      splitOffset: geometry.splitOffset,
      sheetPresented: sheetPresented,
      sheetCovered: sheetCovered,
      child: child,
    );
  }
}

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/shell/shell_sheet_entry.dart';

final NotifierProvider<ShellSheetOccupancyNotifier, ShellSheetOccupancy>
shellSheetOccupancyProvider =
    NotifierProvider.autoDispose<
      ShellSheetOccupancyNotifier,
      ShellSheetOccupancy
    >(ShellSheetOccupancyNotifier.new);

class ShellSheetOccupancy {
  const new(this.routes);

  final Set<ShellSheetEntry> routes;

  bool get hasSheets => routes.isNotEmpty;

  bool get suppressesShellNavigation =>
      routes.any((route) => route.showShellNavigation);

  bool isCovered(Route<dynamic>? shellRoute) {
    if (shellRoute == null) return false;
    return routes.any(
      (route) => identical(route.nearestNonSheetPredecessor, shellRoute),
    );
  }
}

class ShellSheetOccupancyNotifier extends Notifier<ShellSheetOccupancy> {
  final _routes = <ShellSheetEntry>{};
  bool _publishScheduled = false;
  bool _disposed = false;

  @override
  ShellSheetOccupancy build() {
    ref.onDispose(_markDisposed);
    return const ShellSheetOccupancy({});
  }

  void register(ShellSheetEntry route) {
    if (_routes.add(route)) routesChanged();
  }

  void release(ShellSheetEntry route) {
    if (_routes.remove(route)) routesChanged();
  }

  void routesChanged() {
    if (_disposed || _publishScheduled) return;
    _publishScheduled = true;
    WidgetsBinding.instance.scheduleFrameCallback((_) => _publish());
  }

  void _publish() {
    _publishScheduled = false;
    if (_disposed) return;
    state = ShellSheetOccupancy(Set.unmodifiable(_routes));
  }

  void _markDisposed() {
    _disposed = true;
    _routes.clear();
  }
}

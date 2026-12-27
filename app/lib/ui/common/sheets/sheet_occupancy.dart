import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/sheets/sheet_entry.dart';

final NotifierProvider<SheetOccupancyNotifier, SheetOccupancy>
sheetOccupancyProvider =
    NotifierProvider.autoDispose<SheetOccupancyNotifier, SheetOccupancy>(
      SheetOccupancyNotifier.new,
    );

class SheetOccupancy {
  const new(this.routes);

  final Set<SheetEntry> routes;

  bool get hasSheets => routes.isNotEmpty;

  bool get suppressesNavigation => routes.any((route) => route.showsNavigation);

  bool isCovered(Route<dynamic>? shellRoute) {
    if (shellRoute == null) return false;
    return routes.any(
      (route) => identical(route.nearestNonSheetPredecessor, shellRoute),
    );
  }
}

class SheetOccupancyNotifier extends Notifier<SheetOccupancy> {
  final _routes = <SheetEntry>{};
  bool _publishScheduled = false;
  bool _disposed = false;

  @override
  SheetOccupancy build() {
    ref.onDispose(_markDisposed);
    return const SheetOccupancy({});
  }

  void register(SheetEntry route) {
    if (_routes.add(route)) routesChanged();
  }

  void release(SheetEntry route) {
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
    state = SheetOccupancy(Set.unmodifiable(_routes));
  }

  void _markDisposed() {
    _disposed = true;
    _routes.clear();
  }
}

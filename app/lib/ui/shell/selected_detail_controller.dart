import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/id_selection.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/shell/shell_sheet_occupancy.dart';

class SelectedDetailController {
  new({
    required this.ref,
    required this.selection,
    required this.buildPage,
    required this.navigatorContext,
    required this.mounted,
    required this.openOwners,
    required this.openSteps,
    required this.onShownChanged,
  });

  final WidgetRef ref;
  final NotifierProvider<IdSelectionNotifier, String?> selection;
  final ModalRoute<Object?> Function(String id) buildPage;
  final BuildContext? Function() navigatorContext;
  final bool Function() mounted;
  final List<ProviderSubscription<Object?>> Function(String id) openOwners;
  final StepSubscription Function(String id) openSteps;
  final void Function(String? shownID) onShownChanged;

  String? _shownID;
  List<ProviderSubscription<Object?>> _shownSubscriptions = const [];
  StepSubscription? _shownSteps;
  bool _reconcileScheduled = false;
  ModalRoute<Object?>? _page;
  String? _pageID;
  final Set<ModalRoute<Object?>> _flowRemovedPages = {};
  NavigatorState? _rootNavigator;

  late final ProviderSubscription<String?> _selectionSubscription;
  late final ProviderSubscription<Object?> _ledgerSubscription;
  late final ProviderSubscription<ShellLayoutMode> _modeSubscription;
  late final ProviderSubscription<ShellSheetOccupancy> _occupancySubscription;

  String? get shownID => _shownID;

  void start() {
    _selectionSubscription = ref.listenManual(selection, (_, next) {
      _show(next);
      _scheduleReconcile();
    });
    _ledgerSubscription = ref.listenManual(ledgerReadsProvider, (
      previous,
      next,
    ) {
      if (identical(previous, next)) return;
      ref.read(selection.notifier).clear();
    });
    _modeSubscription = ref.listenManual(
      shellLayoutModeProvider,
      (_, _) => _scheduleReconcile(),
    );
    _occupancySubscription = ref.listenManual(
      shellSheetOccupancyProvider,
      (_, _) => _scheduleReconcile(),
    );
    _show(ref.read(selection));
    _scheduleReconcile();
  }

  void dispose() {
    _occupancySubscription.close();
    _selectionSubscription.close();
    _ledgerSubscription.close();
    _show(null);
    _modeSubscription.close();
    _removePageAfterFrame();
  }

  void _show(String? id) {
    if (_shownID == id) return;
    for (final subscription in _shownSubscriptions) {
      subscription.close();
    }
    _shownSteps?.close();
    onShownChanged(id);
    _shownID = id;
    _shownSubscriptions = id == null ? const [] : openOwners(id);
    _shownSteps = id == null ? null : openSteps(id);
  }

  void reconcileNow() {
    final selected = ref.read(selection);
    final phone = ref.read(shellLayoutModeProvider) == ShellLayoutMode.phone;
    final wanted = phone ? selected : null;
    if (_pageID == wanted) return;
    _removePage();
    final context = navigatorContext();
    if (wanted == null || context == null) return;
    if (ref.read(shellSheetOccupancyProvider).hasSheets) return;
    _pushPage(context, wanted);
  }

  void _scheduleReconcile() {
    if (_reconcileScheduled) return;
    _reconcileScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _reconcileScheduled = false;
      if (mounted()) reconcileNow();
    });
  }

  void _pushPage(BuildContext context, String id) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = buildPage(id);
    _rootNavigator = navigator;
    _page = route;
    _pageID = id;
    unawaited(pushAppRoute(context, route, rootNavigator: true));
    unawaited(_clearSelectionWhenPopped(route, id));
  }

  Future<void> _clearSelectionWhenPopped(
    ModalRoute<Object?> route,
    String id,
  ) async {
    await route.completed;
    if (_flowRemovedPages.remove(route) || !mounted()) return;
    if (identical(_page, route)) {
      _page = null;
      _pageID = null;
    }
    if (ref.read(selection) != id) return;
    ref.read(selection.notifier).clear();
  }

  void _removePage() {
    final route = _page;
    _page = null;
    _pageID = null;
    if (route == null || !route.isActive) return;
    _flowRemovedPages.add(route);
    _rootNavigator?.removeRoute(route);
  }

  void _removePageAfterFrame() {
    final route = _page;
    final navigator = _rootNavigator;
    _page = null;
    if (route == null || navigator == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (navigator.mounted && route.isActive) navigator.removeRoute(route);
    });
  }
}

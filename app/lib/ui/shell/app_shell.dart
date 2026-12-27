import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/navigation_metrics_constants.dart';
import 'package:spendwise/ui/common/layout/pane_geometry.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/lists/edge_divider.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/day_ticker.dart';
import 'package:spendwise/ui/shell/desktop_sidebar.dart';
import 'package:spendwise/ui/shell/open_rail.dart';
import 'package:spendwise/ui/shell/phone_bar.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/shell/shell_navigation.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_presenter.dart';
import 'package:spendwise/ui/transactions/history_trends_request.dart';

const _noSafeLeftInset = 0.0;
const _noRailGutter = 0.0;

class AppShell extends ConsumerStatefulWidget {
  const new({super.key, this.bodies = const {}, this.moneySourceId});

  final Map<ShellDestination, WidgetBuilder> bodies;
  final String? Function()? moneySourceId;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  DayTicker? _ticker;
  NewEntryPresentationController? _addController;
  bool _planEntryPickupScheduled = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(newPlanEntryRequestProvider, (_, request) {
      if (request != null) _schedulePlanEntryPickup();
    });
    ref.listenManual(historyTrendsRequestProvider, (_, _) {});
    ref.listenManual(moneySegmentProvider, (_, _) {});
    ref.listenManual(moneySegmentResetProvider, (_, _) {});
    ref.listenManual(pendingBudgetSelectionProvider, (_, _) {});
    _schedulePlanEntryPickup();
  }

  @override
  void dispose() {
    _addController?.ownerDisposed(context);
    _ticker?.dispose();
    _ticker = null;
    super.dispose();
  }

  void _ensureTicker(DateTime Function() clock) {
    if (_ticker?.clock == clock) return;
    _ticker?.dispose();
    _ticker = DayTicker(
      clock: clock,
      onDayChanged: () => ref.invalidate(todayProvider),
    );
  }

  void _openNewEntry(BuildContext context, {bool pickRecurrence = false}) {
    final sourceId = widget.moneySourceId?.call();
    _addController = ref.read(newEntryPresentationControllerProvider);
    unawaited(
      openNewEntry(
        context: context,
        ref: ref,
        sourceId: sourceId,
        pickRecurrence: pickRecurrence,
      ),
    );
  }

  void _schedulePlanEntryPickup() {
    if (_planEntryPickupScheduled) return;
    _planEntryPickupScheduled = true;
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _planEntryPickupScheduled = false;
      if (mounted) _pickUpPlanEntryRequest();
    });
  }

  void _pickUpPlanEntryRequest() {
    final request = ref.read(newPlanEntryRequestProvider);
    if (request == null) return;
    ref.read(newPlanEntryRequestProvider.notifier).consume(request);
    _openNewEntry(context, pickRecurrence: true);
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(selectedDestinationProvider);
    final mode = ref.watch(layoutModeProvider);
    final geometry = resolvePaneGeometry(
      mode: mode,
      windowSize: MediaQuery.sizeOf(context),
      padding: MediaQuery.paddingOf(context),
    );
    final shellRoute = ModalRoute.of(context);
    final sheetCovered = ref.watch(
      sheetOccupancyProvider.select((o) => o.isCovered(shellRoute)),
    );
    final sheetPresented = ref.watch(
      sheetOccupancyProvider.select((o) => o.hasSheets),
    );
    final suppressNavigation = ref.watch(
      sheetOccupancyProvider.select((o) => o.suppressesNavigation),
    );
    _ensureTicker(ref.watch(clockProvider));

    void select(ShellDestination destination) {
      ref.read(selectedDestinationProvider.notifier).value = destination;
    }

    final open = mode == LayoutMode.open;
    final rail = !open
        ? null
        : suppressNavigation
        ? const SizedBox(width: openRailWidth)
        : OpenRail(
            selected: selected,
            onDestinationSelected: select,
            onAdd: () => _openNewEntry(context),
          );
    final stack = _ShellStack(
      selected: selected,
      bodies: widget.bodies,
      mode: mode,
      sheetPresented: sheetPresented,
      splitOffset: geometry.splitOffset,
      sheetCovered: sheetCovered,
      rail: rail,
    );
    if (mode == LayoutMode.desktop) {
      final sidebar = DesktopSidebar(
        selected: selected,
        onDestinationSelected: select,
        onAdd: () => _openNewEntry(context),
      );
      final row = Row(
        children: [
          sidebar,
          const EdgeDivider(axis: Axis.vertical),
          Expanded(child: stack),
        ],
      );
      final body = SafeArea(top: false, bottom: false, child: row);
      return Scaffold(key: const ValueKey('sidebar-layout'), body: body);
    }
    final phoneBar = open
        ? null
        : PhoneBar(
            selected: selected,
            onDestinationSelected: select,
            onAdd: () => _openNewEntry(context),
          );
    return Scaffold(
      key: const ValueKey('mobile-layout'),
      body: stack,
      bottomNavigationBar: phoneBar,
    );
  }
}

class _ShellStack extends StatelessWidget {
  const new({
    required this.selected,
    required this.bodies,
    required this.rail,
    required this.mode,
    required this.sheetPresented,
    required this.splitOffset,
    required this.sheetCovered,
  });

  final ShellDestination selected;
  final Map<ShellDestination, WidgetBuilder> bodies;
  final Widget? rail;
  final LayoutMode mode;
  final bool sheetPresented;
  final double splitOffset;
  final bool sheetCovered;

  @override
  Widget build(BuildContext context) {
    final rail = this.rail;
    final destinationBody = _DestinationBody(
      selected: selected,
      bodies: bodies,
    );
    final padding = MediaQuery.paddingOf(context);
    final gutter = rail == null ? _noRailGutter : openRailGutter;
    final viewportChild = MediaQuery.removePadding(
      context: context,
      removeLeft: rail != null,
      removeRight: rail != null,
      child: destinationBody,
    );
    final viewport = Padding(
      padding: EdgeInsetsDirectional.only(
        start: rail == null ? _noSafeLeftInset : padding.left,
        end: gutter,
      ),
      child: viewportChild,
    );
    final docked = rail == null
        ? null
        : PositionedDirectional(
            end: openRailRightInset,
            bottom: openRailBottomInset,
            child: _ShellRailViewport(rail: rail),
          );
    final content = Stack(fit: StackFit.expand, children: [viewport, ?docked]);
    return PaneScope(
      mode: mode,
      splitOffset: splitOffset,
      sheetCovered: sheetCovered,
      sheetPresented: sheetPresented,
      child: content,
    );
  }
}

class _ShellRailViewport extends StatelessWidget {
  const new({required this.rail});

  final Widget rail;

  @override
  Widget build(BuildContext context) {
    final bounded = LayoutBuilder(
      builder: (context, constraints) {
        final bounds = BoxConstraints(maxHeight: constraints.maxHeight);
        return ConstrainedBox(constraints: bounds, child: rail);
      },
    );
    return SafeArea(left: false, right: false, child: bounded);
  }
}

class _DestinationBody extends StatelessWidget {
  const new({required this.selected, required this.bodies});

  final ShellDestination selected;

  final Map<ShellDestination, WidgetBuilder> bodies;

  @override
  Widget build(BuildContext context) {
    final builder = bodies[selected];
    final body = builder == null ? const SizedBox.shrink() : builder(context);
    return KeyedSubtree(key: ValueKey(selected), child: body);
  }
}

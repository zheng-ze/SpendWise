import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/transactions/daily_list/daily_transactions_screen.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_host.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presenter.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_chrome.dart';
import 'package:spendwise/ui/transactions/history_entry_selection.dart';
import 'package:spendwise/ui/transactions/history_trends_request.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

typedef TrendsRouteBuilder = TransitionRoute<void> Function(
  VoidCallback onEnded,
);

class TransactionsFlow extends FlowBase<TransactionsStep> {
  const new({
    required this.trendsRouteBuilder,
    super.key,
    super.onEnded,
    this.initialScope,
  });

  final TrendsRouteBuilder trendsRouteBuilder;

  final TransactionsScope? initialScope;

  @override
  ConsumerState<TransactionsFlow> createState() => _TransactionsFlowState();
}

class _TransactionsFlowState
    extends FlowBaseState<TransactionsStep, TransactionsFlow> {
  Route<void>? _trendsRoute;
  bool _pickupScheduled = false;

  bool get _consumesTrendsRequests => widget.initialScope == null;

  @override
  void initState() {
    super.initState();
    if (!_consumesTrendsRequests) return;
    ref.listenManual(historyTrendsRequestProvider, (_, request) {
      if (request != null) _schedulePickup();
    });
    _schedulePickup();
  }

  @override
  StepSource<TransactionsStep> get stepNotifier =>
      transactionsViewModelProvider(widget.initialScope).notifier;

  @override
  void handleStepIn(BuildContext context, TransactionsStep step) {
    switch (step) {
      case EntryFormRequested(:final entry):
        _editEntry(context, entry.id);
      case HistoryTrendsRequested():
        _openTrends(context);
    }
  }

  void _editEntry(BuildContext context, String entryId) {
    final paneHosted =
        widget.initialScope == null &&
        ref.read(layoutModeProvider) != LayoutMode.phone;
    if (!paneHosted) {
      unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));
      return;
    }
    if (ref.read(historyEntrySelectionProvider) == entryId) return;
    ref.invalidate(entryFormViewModelProvider(entryId));
    ref.read(historyEntrySelectionProvider.notifier).value = entryId;
  }

  void _openTrends(BuildContext context) {
    if (_trendsRoute != null) return;
    final route = widget.trendsRouteBuilder(_closeTrends);
    _trendsRoute = route;
    unawaited(pushAppRoute(context, route));
    unawaited(
      route.completed.whenComplete(() {
        if (!identical(_trendsRoute, route)) return;
        _trendsRoute = null;
        if (mounted && _consumesTrendsRequests) _schedulePickup();
      }),
    );
  }

  void _schedulePickup() {
    if (_pickupScheduled) return;
    _pickupScheduled = true;
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pickupScheduled = false;
      if (mounted) _pickUpTrendsRequest();
    });
  }

  void _pickUpTrendsRequest() {
    final request = ref.read(historyTrendsRequestProvider);
    if (request == null) return;
    final context = navigatorContext;
    if (context == null) return;
    final route = _trendsRoute;
    if (route != null && !route.isActive) return;
    if (route == null) _openTrends(context);
    ref.read(historyTrendsRequestProvider.notifier).consume(request);
  }

  void _closeTrends() {
    final context = navigatorContext;
    if (context == null) return;
    Navigator.of(context).pop();
  }

  @override
  Widget buildRoot(BuildContext context) {
    Widget screen(PagePresentation presentation) => TransactionsScreen(
      scope: widget.initialScope,
      onBackPressed: showsOwnBackButton ? goBack : null,
      presentation: presentation,
    );

    if (widget.initialScope != null) {
      return screen(PagePresentation.fullPage);
    }
    return _HistoryPaneHost(pageBuilder: screen);
  }
}

class _HistoryPaneHost extends ConsumerWidget {
  const new({required this.pageBuilder});

  final Widget Function(PagePresentation presentation) pageBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(layoutModeProvider) == LayoutMode.phone;
    final entryId = ref.watch(historyEntrySelectionProvider);
    final showsPane = !phone && entryId != null;
    final draftDate = showsPane
        ? ref.watch(
            entryFormViewModelProvider(entryId)
                .select((s) => s.value?.draft.date),
          )
        : null;
    final clear = ref.read(historyEntrySelectionProvider.notifier).clear;
    PaneDetail? detail;
    if (showsPane) {
      detail = PaneDetail(
        id: entryId,
        title: editEntryTitle,
        subtitle: draftDate == null ? null : formatEntryDate(draftDate),
        onClose: clear,
        bodyBuilder: (_) => EditEntryHost(
          entryId: entryId,
          frame: EntryFormFrame.pane,
          onDismiss: clear,
        ),
      );
    }
    return PaneHost(
      pageBuilder: (_, presentation) => pageBuilder(presentation),
      detail: detail,
    );
  }
}

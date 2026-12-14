import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/feedback/destructive_confirmation.dart';
import 'package:spendwise/ui/common/layout/headered_page.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_session.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_screen.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_view_model.dart';
import 'package:spendwise/ui/plans/plan_form/plan_form.dart';
import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';
import 'package:spendwise/ui/plans/plan_list/plans_list_view.dart';
import 'package:spendwise/ui/shell/selected_detail_controller.dart';

// MARK: - Constants
const _deleteBodyText = 'Entries it already added stay in History.';

// MARK: - PlansFlow
class PlansFlow extends FlowBase<PlanDetailStep> {
  const PlansFlow({super.key, required this.header});

  final Widget header;

  @override
  ConsumerState<PlansFlow> createState() => _PlansFlowState();
}

// MARK: - PlansFlowState
class _PlansFlowState extends FlowBaseState<PlanDetailStep, PlansFlow> {
  late final SelectedDetailController _detail = SelectedDetailController(
    ref: ref,
    selection: selectedPlanProvider,
    buildPage: _buildDetailPage,
    navigatorContext: () => navigatorContext,
    mounted: () => mounted,
    openOwners: _openOwners,
    onShownChanged: _onShownChanged,
  );

  SheetSession? _editSheet;

  void Function(PlanDetailStep step)? _forwardStep;

  void Function()? _closeDetailSteps;

  void Function()? _closeListSteps;

  // MARK: - Lifecycle

  @override
  void initState() {
    super.initState();
    _detail.start();
    _closeListSteps = listenToSteps(
      ref,
      planListViewModelProvider.notifier,
      _handleListStep,
    );
  }

  @override
  void dispose() {
    _closeListSteps?.call();
    _closeListSteps = null;
    _detail.dispose();
    _editSheet?.retire();
    _editSheet = null;
    super.dispose();
  }

  ModalRoute<Object?> _buildDetailPage(String planID) =>
      MaterialPageRoute<Object?>(
        builder: (_) => PlanDetailScreen(planID: planID),
      );

  // MARK: - Plan Subscriptions

  void _onShownChanged(String? shownID) {
    _closeDetailSteps?.call();
    _closeDetailSteps = null;
    _editSheet?.retire();
  }

  List<ProviderSubscription<Object?>> _openOwners(String planID) {
    final provider = planDetailViewModelProvider(planID);
    final detail = ref.listenManual(provider, (_, next) {
      _clearSelectionWhenMissing(planID, next.value?.phase);
    });
    _closeDetailSteps = listenToSteps(
      ref,
      provider.notifier,
      (PlanDetailStep step) => _forwardStep?.call(step),
    );
    return [detail];
  }

  void _clearSelectionWhenMissing(String planID, PlanDetailPhase? phase) {
    if (phase != PlanDetailPhase.deleted) return;
    if (_detail.shownID != planID) return;
    ref.read(selectedPlanProvider.notifier).clear();
  }

  // MARK: - Steps

  @override
  void Function() subscribeToStep(void Function(PlanDetailStep step) handle) {
    _forwardStep = handle;
    return () => _forwardStep = null;
  }

  @override
  void handleStep(BuildContext context, PlanDetailStep step) {
    final planID = _detail.shownID;
    if (planID == null) return;
    switch (step) {
      case PlanEditRequested():
        _openEditSession(context, planID);
      case PlanDeleteRequested():
        unawaited(_confirmDetailDelete(context, planID));
    }
  }

  void _handleListStep(PlanListStep step) {
    final context = navigatorContext;
    if (context == null) return;
    switch (step) {
      case PlanAttentionEditRequested(:final planID):
        _openEditSession(context, planID);
      case PlanAttentionDeleteRequested(:final planID):
        unawaited(_confirmListDelete(context, planID));
    }
  }

  void _openEditSession(BuildContext context, String planID) {
    if (_editSheet != null) return;
    final sheet = SheetSession();
    _editSheet = sheet;
    void trackRoute(AppSheetRoute<void> route) {
      sheet.route = route;
      unawaited(_releaseEditSheetWhenClosed(route, sheet));
    }

    unawaited(
      showPlanFormSheet(
        context: context,
        planID: planID,
        onRouteCreated: trackRoute,
      ),
    );
  }

  Future<void> _releaseEditSheetWhenClosed(
    AppSheetRoute<void> route,
    SheetSession sheet,
  ) async {
    await route.completed;
    if (identical(_editSheet, sheet)) _editSheet = null;
  }

  Future<void> _confirmDetailDelete(BuildContext context, String planID) async {
    final name = ref.read(planDetailViewModelProvider(planID)).value?.name;
    if (name == null) return;

    final confirmed = await _askDelete(context, name);
    if (!confirmed || !mounted || _detail.shownID != planID) return;
    ref.read(planDetailViewModelProvider(planID).notifier).deletePlan();
    ref.read(selectedPlanProvider.notifier).clear();
    _detail.reconcileNow();
  }

  Future<void> _confirmListDelete(BuildContext context, String planID) async {
    final rows = ref.read(planListViewModelProvider).value?.rows ?? const [];
    final name = rows.where((row) => row.id == planID).firstOrNull?.name;
    if (name == null) return;

    final confirmed = await _askDelete(context, name);
    if (!confirmed || !mounted) return;
    final wasShown = _detail.shownID == planID;
    ref.read(planListViewModelProvider.notifier).deletePlan(planID);
    if (wasShown) _detail.reconcileNow();
  }

  Future<bool> _askDelete(BuildContext context, String name) =>
      showDestructiveConfirmation(
        context,
        title: 'Delete the $name plan?',
        body: _deleteBodyText,
      );

  @override
  Widget buildRoot(BuildContext context) =>
      HeaderedPage(header: widget.header, body: const PlansRoot());
}

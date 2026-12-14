import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_screen.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_detail_view_model.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_edit_actions_sheet.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_edit_sheet.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_limit_editor_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_category_picker.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_form.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_form_view_model.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_scope_options.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_list_view_model.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/feedback/destructive_confirmation.dart';
import 'package:spendwise/ui/common/layout/headered_page.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_session.dart';
import 'package:spendwise/ui/shell/selected_detail_controller.dart';

// MARK: - Constants

const _deleteBodyText =
    'Your entries stay as they are. Only the limit is removed.';

// MARK: - BudgetsFlow
class BudgetsFlow extends FlowBase<BudgetsStep> {
  const BudgetsFlow({super.key, required this.header});

  final Widget header;

  @override
  ConsumerState<BudgetsFlow> createState() => _BudgetsFlowState();
}

// MARK: - BudgetsFlowState
class _BudgetsFlowState extends FlowBaseState<BudgetsStep, BudgetsFlow> {
  late final SelectedDetailController _detail = SelectedDetailController(
    ref: ref,
    selection: selectedBudgetProvider,
    buildPage: _buildDetailPage,
    navigatorContext: () => navigatorContext,
    mounted: () => mounted,
    openOwners: _openOwners,
    onShownChanged: _onShownChanged,
  );

  late final ProviderSubscription<String?> _pendingSelection;

  _FormSession? _formSession;
  _EditSession? _editSession;
  void Function()? _closeDetailSteps;

  // MARK: - Lifecycle

  @override
  void initState() {
    super.initState();
    _detail.start();
    _pendingSelection = ref.listenManual(
      pendingBudgetSelectionProvider,
      (_, next) => _applyPendingSelection(next),
      fireImmediately: true,
    );
  }

  void _onShownChanged(String? _) {
    _closeDetailSteps?.call();
    _closeDetailSteps = null;
    _editSession?.sheet.retire();
  }

  void _applyPendingSelection(String? budgetID) {
    if (budgetID == null) return;
    // Providers cannot be written during build, and this can fire while the flow mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(pendingBudgetSelectionProvider) != budgetID) return;
      ref.read(pendingBudgetSelectionProvider.notifier).clear();
      ref.read(selectedBudgetProvider.notifier).select(budgetID);
    });
  }

  @override
  void dispose() {
    _pendingSelection.close();
    _closeDetailSteps?.call();
    _detail.dispose();
    _editSession?.sheet.retire();
    _formSession?.sheet.end();
    _formSession = null;
    super.dispose();
  }

  ModalRoute<Object?> _buildDetailPage(String budgetID) =>
      MaterialPageRoute<Object?>(
        builder: (_) => BudgetDetailScreen(budgetID: budgetID),
      );

  // MARK: - View Model Contracts

  BudgetDetailNotifier _detailViewModel(String budgetID) =>
      ref.read(budgetDetailViewModelProvider(budgetID).notifier);

  BudgetFormViewModel _formViewModel(BudgetDraftKey draftKey) =>
      ref.read(budgetFormViewModelProvider(draftKey).notifier);

  // MARK: - List Navigation

  @override
  void Function() subscribeToStep(void Function(BudgetsStep step) handle) =>
      listenToSteps(ref, budgetsListViewModelProvider.notifier, handle);

  @override
  void handleStep(BuildContext context, BudgetsStep step) {
    switch (step) {
      case BudgetFormRequested():
        _openBudgetForm(context);
      case BudgetEditRequested():
        break;
    }
  }

  // MARK: - Budget Subscriptions

  List<ProviderSubscription<Object?>> _openOwners(String budgetID) {
    final context = ref.listenManual(
      budgetDetailContextProvider(budgetID),
      (_, _) {},
    );
    final detail = ref.listenManual(budgetDetailViewModelProvider(budgetID), (
      _,
      next,
    ) {
      _clearSelectionWhenMissing(budgetID, next.value?.phase);
    });
    _closeDetailSteps?.call();
    _closeDetailSteps = _detailViewModel(budgetID).steps
        .listen((step) => unawaited(_handleDetailStep(budgetID, step)));
    return [context, detail];
  }

  void _clearSelectionWhenMissing(String budgetID, BudgetDetailPhase? phase) {
    if (phase != BudgetDetailPhase.deleted) return;
    if (_detail.shownID != budgetID) return;
    ref.read(selectedBudgetProvider.notifier).clear();
  }

  Future<void> _handleDetailStep(String budgetID, BudgetsStep step) async {
    if (step is! BudgetEditRequested) return;
    if (_detail.shownID != budgetID) return;
    final context = navigatorContext;
    if (context == null) return;

    final detail = _detailViewModel(budgetID);
    if (_editSession != null) return;
    final ledger = ref.read(ledgerProvider);
    if (ledger == null || detail.liveLimit == null) return;

    final session = _EditSession(budgetID, ledger);
    _editSession = session;
    try {
      final action = await showBudgetEditActionsSheet(
        context: context,
        onRouteCreated: (route) => session.sheet.route = route,
      );
      if (action == null || !_editStillValid(session)) return;
      switch (action) {
        case BudgetEditAction.changeLimit:
          await _openLimitEditor(session);
        case BudgetEditAction.delete:
          await _confirmDelete(session);
      }
    } finally {
      _endEditSession(session);
    }
  }

  // Retiring removes only the session's sheet route. An open delete confirmation is a plain modal route
  // the Flow does not track, so it stays up and its Delete fails this gate without writing. Nothing can
  // replace the ledger or change the shown budget while it blocks the screen.
  bool _editStillValid(_EditSession session) {
    if (!mounted || session.sheet.retired) return false;
    if (_detail.shownID != session.budgetID) return false;
    final sameLedger = identical(
      ref.read(ledgerProvider),
      session.ledgerIdentity,
    );
    if (!sameLedger) return false;
    return _detailViewModel(session.budgetID).liveLimit != null;
  }

  Future<void> _confirmDelete(_EditSession session) async {
    final context = navigatorContext;
    final title = ref
        .read(budgetDetailViewModelProvider(session.budgetID))
        .value
        ?.title;
    if (context == null || title == null) return;

    final confirmed = await showDestructiveConfirmation(
      context,
      title: 'Delete the $title budget?',
      body: _deleteBodyText,
    );
    if (!confirmed || !_editStillValid(session)) return;
    _detailViewModel(session.budgetID).deleteBudget();
    ref.read(selectedBudgetProvider.notifier).clear();
    _detail.reconcileNow();
  }

  Future<void> _openLimitEditor(_EditSession session) async {
    final context = navigatorContext;
    final current = _detailViewModel(session.budgetID).liveLimit;
    if (context == null || current == null) return;

    final draftKey = BudgetLimitDraftKey(
      budgetID: session.budgetID,
      initialLimit: current,
    );
    final provider = budgetLimitEditorViewModelProvider(draftKey);
    session.sheet.closeSteps = listenToSteps(ref, provider.notifier, (
      BudgetLimitEditorStep step,
    ) {
      if (session.sheet.retired) return;
      session.sheet.dismiss();
    });
    await showBudgetLimitEditSheet(
      context: context,
      draftKey: draftKey,
      onRouteCreated: (route) {
        session.sheet.route = route;
        unawaited(_endEditSessionWhenClosed(route, session));
      },
    );
  }

  void _endEditSession(_EditSession session) {
    session.sheet.end();
    if (identical(_editSession, session)) _editSession = null;
  }

  // MARK: - Form Navigation

  Future<void> _endFormSessionWhenClosed(
    AppSheetRoute<void> route,
    _FormSession session,
  ) async {
    await route.completed;
    _endFormSession(session);
  }

  Future<void> _endEditSessionWhenClosed(
    AppSheetRoute<void> route,
    _EditSession session,
  ) async {
    await route.completed;
    _endEditSession(session);
  }

  void _endFormSession(_FormSession session) {
    session.sheet.end();
    if (identical(_formSession, session)) _formSession = null;
  }

  void _openBudgetForm(BuildContext context) {
    if (_formSession != null) return;
    final draftKey = BudgetDraftKey();
    final session = _FormSession(draftKey);
    _formSession = session;
    final provider = budgetFormViewModelProvider(draftKey);
    session.sheet.closeSteps = listenToSteps(
      ref,
      provider.notifier,
      (BudgetFormStep step) => unawaited(_handleFormStep(session, step)),
    );
    unawaited(
      showBudgetFormSheet(
        context: context,
        draftKey: draftKey,
        onRouteCreated: (route) {
          session.sheet.route = route;
          unawaited(_endFormSessionWhenClosed(route, session));
        },
      ),
    );
  }

  Future<void> _handleFormStep(
    _FormSession session,
    BudgetFormStep step,
  ) async {
    switch (step) {
      case BudgetFormPickCategoryRequested():
        await _pickScope(session);
      case BudgetFormSaved():
        session.sheet.dismiss();
    }
  }

  Future<void> _pickScope(_FormSession session) async {
    final context = navigatorContext;
    final formState = ref
        .read(budgetFormViewModelProvider(session.draftKey))
        .value;
    if (context == null || formState == null) return;

    final chosen = await showBudgetCategoryPickerSheet(
      context: context,
      options: budgetScopeOptions(formState.ledgerState),
      selected: formState.scope,
    );
    final formRoute = session.sheet.route;
    if (chosen == null || !mounted || !identical(_formSession, session)) return;
    if (formRoute == null || !formRoute.isActive) return;
    _formViewModel(session.draftKey).applyPickedScope(chosen);
  }

  @override
  Widget buildRoot(BuildContext context) =>
      HeaderedPage(header: widget.header, body: const BudgetsRoot());
}

// MARK: - FormSession
class _FormSession {
  _FormSession(this.draftKey);

  final BudgetDraftKey draftKey;
  final sheet = SheetSession();
}

// MARK: - EditSession
class _EditSession {
  _EditSession(this.budgetID, this.ledgerIdentity);

  final String budgetID;
  final Object ledgerIdentity;
  final sheet = SheetSession();
}

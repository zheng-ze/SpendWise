import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/keep_alive_hold.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';
import 'package:spendwise/ui/common/pickers/receipt_choice_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_presentation.dart';
import 'package:spendwise/ui/transactions/entry/entry_form.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_step.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_step_handlers.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_entry_coordinator.dart';

final Provider<NewEntryPresentationController>
newEntryPresentationControllerProvider =
    Provider.autoDispose<NewEntryPresentationController>((ref) {
      ref.listen(entryFormViewModelProvider(null), (_, _) {});
      final controller = NewEntryPresentationController(ref);
      ref.onDispose(controller.dispose);
      return controller;
    });

const ValueKey<String> newEntryFormKey = ValueKey('new-entry-form');

Future<void> openNewEntry({
  required BuildContext context,
  required WidgetRef ref,
  String? sourceId,
  bool pickRecurrence = false,
}) {
  final controller = ref.read(newEntryPresentationControllerProvider);
  return controller.open(
    context: context,
    ref: ref,
    sourceId: sourceId,
    pickRecurrence: pickRecurrence,
  );
}

class NewEntryPresentationController {
  new(this._providerRef);

  final Ref _providerRef;
  _AddSession? _session;
  final _keepAlive = KeepAliveHold();
  bool _disposed = false;

  Future<void> open({
    required BuildContext context,
    required WidgetRef ref,
    String? sourceId,
    bool pickRecurrence = false,
  }) {
    if (_disposed || _session != null) return Future<void>.value();
    final session = _AddSession(
      _providerRef,
      this,
      WeakReference(context),
      ref,
    );
    _session = session;
    _keepAlive.acquire(_providerRef);
    final started = _start(context, session, sourceId, pickRecurrence);
    unawaited(
      started.onError<FlutterError>(
        (error, stack) => _fail(session, error, stack),
      ),
    );
    return session.completion.future;
  }

  void ownerDisposed(BuildContext owner) {
    final session = _session;
    if (session == null || !identical(session.owner.target, owner)) return;
    session.retire();
    if (session.routeInstalled) return session.removeOutsideCallback();
    _release(session);
  }

  void dispose() {
    _disposed = true;
    _keepAlive.release();
    final session = _session;
    if (session == null) return;
    session.retire();
    if (!session.routeInstalled) return _finish(session);
    session.removeOutsideCallback();
  }

  Future<void> _start(
    BuildContext context,
    _AddSession session,
    String? sourceId,
    bool pickRecurrence,
  ) async {
    try {
      final presented = await _present(
        context,
        session,
        sourceId,
        pickRecurrence,
      );
      if (!presented) _release(session);
    } on Exception catch (error, stack) {
      _fail(session, error, stack);
    }
  }

  void _fail(_AddSession session, Object error, StackTrace stack) {
    if (!session.retired) _report(error, stack);
    _abort(session);
  }

  void _abort(_AddSession session) {
    session.close();
    if (session.routeInstalled) return;
    session.discardRoute();
    _release(session);
  }

  Future<bool> _present(
    BuildContext context,
    _AddSession session,
    String? sourceId,
    bool pickRecurrence,
  ) async {
    session.beginOpening(sourceId, pickRecurrence: pickRecurrence);
    final attempt = session.beginAttempt(resetReceipt: true);
    final initial = sheetPresentationForMode(
      session.ref.read(layoutModeProvider),
    );
    session.listenForSteps();
    Widget buildEntryForm(BuildContext context) =>
        EntryForm(key: newEntryFormKey, onRetry: session.retryInitialization);
    unawaited(
      showAppSheet<void>(
        context,
        presentation: initial,
        showsNavigation: true,
        presentationResolver: _liveResolver(initial),
        onRouteCreated: session.attach,
        builder: buildEntryForm,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => session.markMounted());
    await session.finishAttempt(attempt);
    if (!session.eligible) session.close();
    return true;
  }

  AppSheetPresentation Function(BuildContext) _liveResolver(
    AppSheetPresentation initial,
  ) => (routeContext) {
    final mode = LayoutModeScope.maybeOf(routeContext);
    if (mode == null) return initial;
    return sheetPresentationForMode(mode);
  };

  bool _owns(_AddSession session) => !_disposed && identical(_session, session);

  void _release(_AddSession session) {
    session.retire();
    unawaited(_finishAfterCleanup(session));
  }

  Future<void> _finishAfterCleanup(_AddSession session) async {
    await session.cleanedUp;
    _finish(session);
  }

  void _finish(_AddSession session) {
    if (!identical(_session, session)) return;
    _session = null;
    _keepAlive.release();
    if (!session.completion.isCompleted) session.completion.complete();
  }

  void _invalidateReceiptCoordinator() {
    if (_disposed) return;
    _providerRef.invalidate(receiptEntryCoordinatorProvider(null));
  }

  void _report(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'spendwise',
        context: ErrorDescription('while opening a new entry'),
      ),
    );
  }
}

class _AddAttempt {
  const new({
    required this.attempt,
    required this.future,
    required this.notifier,
  });

  final int attempt;

  final Future<EntryFormViewState> future;

  final EntryFormNotifier notifier;
}

class _AddSession {
  new(this._providerRef, this._controller, this.owner, this.ref);

  final Ref _providerRef;
  final NewEntryPresentationController _controller;
  final WeakReference<BuildContext> owner;
  final WidgetRef ref;
  final completion = Completer<void>();
  final _cleaned = Completer<void>();
  AppSheetRoute<void>? route;
  AppSheetRoute<ReceiptChoice>? _receiptRoute;
  StepSubscription? _steps;
  EntryRouteStep? _pendingStep;
  bool retired = false;
  bool _mounted = false;
  String? _sourceId;
  bool _pickRecurrence = false;
  int _attempt = 0;
  bool _prefillApplied = false;
  bool _initializing = false;

  bool get eligible =>
      !retired &&
      _controller._owns(this) &&
      (owner.target?.mounted ?? false) &&
      (route?.isActive ?? true);

  void beginOpening(String? sourceId, {required bool pickRecurrence}) {
    _sourceId = sourceId;
    _pickRecurrence = pickRecurrence;
  }

  _AddAttempt beginAttempt({required bool resetReceipt}) {
    final attempt = ++_attempt;
    _initializing = true;
    final formProvider = entryFormViewModelProvider(null);
    _providerRef.invalidate(formProvider);
    if (resetReceipt) {
      _providerRef.invalidate(receiptEntryCoordinatorProvider(null));
    }
    final notifier = _providerRef.read(formProvider.notifier)
      ..bindAddLifetime(() => !retired && _attempt == attempt);
    return _AddAttempt(
      attempt: attempt,
      future: _providerRef.read(formProvider.future),
      notifier: notifier,
    );
  }

  void retryInitialization() => unawaited(retryLoad());

  Future<void> retryLoad() async {
    if (retired || _initializing) return;
    if (!_controller._owns(this)) return;
    final current = _providerRef.read(entryFormViewModelProvider(null));
    if (!current.hasError) return;
    await finishAttempt(beginAttempt(resetReceipt: false));
  }

  Future<void> finishAttempt(_AddAttempt start) async {
    try {
      try {
        await start.future;
      } on Exception catch (_) {
        return;
      }
      if (!eligible || _attempt != start.attempt || _prefillApplied) return;
      _prefillApplied = true;
      final sourceId = _sourceId;
      if (sourceId != null) start.notifier.prefillSource(sourceId);
      if (_pickRecurrence) start.notifier.requestPickRecurrence();
    } finally {
      _initializing = false;
    }
  }

  void listenForSteps() {
    final emitter = _providerRef.read(
      entryFormViewModelProvider(null).notifier,
    );
    _steps = emitter.steps.listen(_receive);
  }

  void _receive(EntryFormStep step) {
    switch (step) {
      case EntryDismissRequested():
        close();
      case EntryRouteStep():
        _dispatchWhenMounted(step);
    }
  }

  void _dispatchWhenMounted(EntryRouteStep step) {
    if (!_mounted) {
      _pendingStep = step;
      return;
    }
    _dispatch(step);
  }

  void attach(AppSheetRoute<void> created) {
    route = created;
    unawaited(_retireWhenPopped(created));
    unawaited(_releaseWhenCompleted(created));
  }

  Future<void> _retireWhenPopped(AppSheetRoute<void> created) async {
    await created.popped;
    retire();
  }

  Future<void> _releaseWhenCompleted(AppSheetRoute<void> created) async {
    await created.completed;
    _controller._release(this);
  }

  void markMounted() {
    _mounted = true;
    final step = _pendingStep;
    _pendingStep = null;
    if (step != null) _dispatch(step);
  }

  void _dispatch(EntryRouteStep step) {
    final context = owner.target;
    final liveRoute = route;
    if (context == null || liveRoute == null || !eligible) return;
    dispatchEntryFormStep(
      context,
      ref,
      null,
      step,
      useRootNavigator: true,
      isCurrent: () => eligible,
      sheetPresentation: liveRoute.resolveLive,
      onReceiptRouteCreated: (created) => _receiptRoute = created,
    );
  }

  Future<void> get cleanedUp => _cleaned.future;

  bool get routeInstalled => route?.navigator != null;

  void retire() {
    if (retired) return;
    retired = true;
    _steps?.close();
    _steps = null;
    _pendingStep = null;
    scheduleMicrotask(_completeCleanup);
  }

  void _completeCleanup() {
    final receiptRoute = _receiptRoute;
    _receiptRoute = null;
    final navigator = receiptRoute?.navigator;
    if (receiptRoute != null && navigator != null && navigator.mounted) {
      if (receiptRoute.isActive) navigator.removeRoute(receiptRoute);
    }
    _controller._invalidateReceiptCoordinator();
    _cleaned.complete();
  }

  void close() {
    retire();
    final addRoute = route;
    final navigator = addRoute?.navigator;
    if (addRoute == null || navigator == null || !addRoute.isActive) return;
    if (addRoute.isCurrent) {
      navigator.pop();
      return;
    }
    navigator.removeRoute(addRoute);
  }

  void removeOutsideCallback() {
    final addRoute = route;
    if (addRoute == null) return;
    scheduleMicrotask(() => _removeActive(addRoute));
  }

  void _removeActive(AppSheetRoute<void> addRoute) {
    final navigator = addRoute.navigator;
    if (navigator == null || !navigator.mounted || !addRoute.isActive) return;
    navigator.removeRoute(addRoute);
  }

  void discardRoute() => route?.dispose();
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/keep_alive_hold.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/shell/shell_sheet_presentation.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';

final Provider<EditEntryPresentationController>
editEntryPresentationControllerProvider =
    Provider.autoDispose<EditEntryPresentationController>((ref) {
      final controller = EditEntryPresentationController(ref);
      ref.onDispose(controller.dispose);
      return controller;
    });

final class _ClaimToken;

class EditEntryPresentationController {
  new(this._providerRef);

  final Ref _providerRef;
  final _owners = <String, _ClaimToken>{};
  AppSheetRoute<void>? _route;
  final _keepAlive = KeepAliveHold();
  bool _disposed = false;

  Future<void> open({
    required BuildContext context,
    required String entryId,
    required Widget Function(VoidCallback onDismiss) buildHost,
  }) {
    if (_disposed || _route != null) return Future<void>.value();
    _providerRef.invalidate(entryFormViewModelProvider(entryId));
    _keepAlive.acquire(_providerRef);
    AppSheetRoute<void>? created;
    var shown = false;
    void close() => _close(created);
    try {
      unawaited(
        showAppSheet<void>(
          context,
          presentation: shellSheetPresentation(context),
          presentationResolver: shellSheetPresentation,
          showShellNavigation: true,
          onRouteCreated: (route) {
            created = route;
            _route = route;
            unawaited(_releaseWhenCompleted(route));
          },
          builder: (_) => buildHost(close),
        ),
      );
      shown = true;
    } finally {
      if (!shown) {
        created?.dispose();
        _route = null;
        _keepAlive.release();
      }
    }
    return created?.completed ?? Future<void>.value();
  }

  Object claim(String entryId) {
    final token = _ClaimToken();
    _owners[entryId] = token;
    return token;
  }

  bool owns(String entryId, Object token) =>
      !_disposed && identical(_owners[entryId], token);

  void release(String entryId, Object token) {
    if (identical(_owners[entryId], token)) _owners.remove(entryId);
  }

  void dispose() {
    _disposed = true;
    _keepAlive.release();
    _owners.clear();
  }

  Future<void> _releaseWhenCompleted(AppSheetRoute<void> route) async {
    await route.completed;
    _release(route);
  }

  void _release(AppSheetRoute<void> route) {
    if (!identical(_route, route)) return;
    _route = null;
    _keepAlive.release();
  }

  void _close(AppSheetRoute<void>? route) {
    final navigator = route?.navigator;
    if (route == null || navigator == null || !route.isActive) return;
    if (route.isCurrent) return navigator.pop();
    navigator.removeRoute(route);
  }
}

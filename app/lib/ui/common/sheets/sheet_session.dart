import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';

void dismissSheetRoute(ModalRoute<Object?>? route) {
  final navigator = route?.navigator;
  if (route == null || navigator == null || !route.isActive) return;
  if (route.isCurrent) {
    navigator.pop();
  } else {
    navigator.removeRoute(route);
  }
}

class SheetSession {
  AppSheetRoute<void>? route;
  StepSubscription? steps;
  bool retired = false;

  void end() {
    steps?.close();
    steps = null;
  }

  void retire() {
    if (retired) return;
    retired = true;
    end();
    final route = this.route;
    final navigator = route?.navigator;
    if (route == null || navigator == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (navigator.mounted && route.isActive) navigator.removeRoute(route);
    });
  }

  void dismiss() => dismissSheetRoute(route);
}

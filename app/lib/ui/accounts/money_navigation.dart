import 'package:flutter/material.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';

class MoneyTransactionsRoute extends AppPageRoute<void> {
  MoneyTransactionsRoute({
    required this.preferredSourceId,
    required super.builder,
  });

  final String? preferredSourceId;
}

String? scopedRegisterSourceId(NavigatorState? navigator) {
  if (navigator == null) return null;
  Route<Object?>? top;
  navigator.popUntil((route) {
    top = route;
    return true;
  });
  final route = top;
  return route is MoneyTransactionsRoute ? route.preferredSourceId : null;
}

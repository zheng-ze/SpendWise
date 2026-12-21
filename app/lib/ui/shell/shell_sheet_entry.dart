import 'package:flutter/widgets.dart';

abstract interface class ShellSheetEntry {
  bool get showShellNavigation;

  Route<dynamic>? get nearestNonSheetPredecessor;
}

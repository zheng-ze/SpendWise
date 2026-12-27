import 'package:flutter/widgets.dart';

abstract interface class SheetEntry {
  bool get showsNavigation;

  Route<dynamic>? get nearestNonSheetPredecessor;
}

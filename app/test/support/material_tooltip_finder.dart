import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder findMaterialTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

import 'package:material_ui/material_ui.dart';

abstract class AppPageRoute<T> extends MaterialPageRoute<T> {
  new({required super.builder});
}

Future<T?> pushAppRoute<T>(
  BuildContext context,
  Route<T> route, {
  bool rootNavigator = false,
}) => Navigator.of(context, rootNavigator: rootNavigator).push(route);

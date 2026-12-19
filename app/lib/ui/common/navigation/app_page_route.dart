import 'package:flutter/material.dart';

abstract class AppPageRoute<T> extends MaterialPageRoute<T> {
  AppPageRoute({required super.builder});
}

Future<T?> pushAppRoute<T>(
  BuildContext context,
  Route<T> route, {
  bool rootNavigator = false,
}) => Navigator.of(context, rootNavigator: rootNavigator).push(route);

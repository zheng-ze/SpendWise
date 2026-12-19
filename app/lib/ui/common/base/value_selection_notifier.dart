import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class ValueSelectionNotifier<T> extends Notifier<T> {
  T initial();

  @override
  T build() => initial();

  void set(T value) => state = value;
}

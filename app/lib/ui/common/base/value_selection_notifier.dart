import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class ValueSelectionNotifier<T> extends Notifier<T> {
  T initial();

  @override
  T build() => initial();

  T get value => state;

  set value(T next) => state = next;
}

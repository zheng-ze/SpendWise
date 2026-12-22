import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

class IdSelectionNotifier extends ValueSelectionNotifier<String?> {
  @override
  String? initial() => null;

  void clear() => value = null;
}

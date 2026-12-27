import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

enum ShellDestination { overview, history, money, settings }

class SelectedDestinationNotifier
    extends ValueSelectionNotifier<ShellDestination> {
  @override
  ShellDestination initial() => ShellDestination.overview;
}

final NotifierProvider<SelectedDestinationNotifier, ShellDestination>
selectedDestinationProvider =
    NotifierProvider.autoDispose<SelectedDestinationNotifier, ShellDestination>(
      SelectedDestinationNotifier.new,
    );

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

class ShellRequest extends Equatable {
  const new({required this.occurrence});

  final int occurrence;

  @override
  List<Object?> get props => [occurrence];
}

class ShellNavigationController extends Notifier<ShellRequest?> {
  int _lastOccurrence = 0;

  @override
  ShellRequest? build() => null;

  void openHistoryTrends() {
    _lastOccurrence += 1;
    state = ShellRequest(occurrence: _lastOccurrence);
    ref
        .read(selectedDestinationProvider.notifier)
        .set(ShellDestination.history);
  }

  void consume(ShellRequest request) {
    if (state != request) return;
    state = null;
  }
}

final NotifierProvider<ShellNavigationController, ShellRequest?>
shellNavigationProvider =
    NotifierProvider.autoDispose<ShellNavigationController, ShellRequest?>(
      ShellNavigationController.new,
    );

class NewPlanEntryRequestController extends Notifier<ShellRequest?> {
  int _lastOccurrence = 0;

  @override
  ShellRequest? build() => null;

  void openNewPlanEntry() {
    _lastOccurrence += 1;
    state = ShellRequest(occurrence: _lastOccurrence);
  }

  void consume(ShellRequest request) {
    if (state != request) return;
    state = null;
  }
}

final NotifierProvider<NewPlanEntryRequestController, ShellRequest?>
newPlanEntryRequestProvider =
    NotifierProvider.autoDispose<NewPlanEntryRequestController, ShellRequest?>(
      NewPlanEntryRequestController.new,
    );

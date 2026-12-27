import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OneShotRequest extends Equatable {
  const new({required this.occurrence});

  final int occurrence;

  @override
  List<Object?> get props => [occurrence];
}

class OneShotRequestNotifier extends Notifier<OneShotRequest?> {
  int _lastOccurrence = 0;

  @override
  OneShotRequest? build() => null;

  void request() {
    _lastOccurrence += 1;
    state = OneShotRequest(occurrence: _lastOccurrence);
  }

  void consume(OneShotRequest request) {
    if (state != request) return;
    state = null;
  }
}

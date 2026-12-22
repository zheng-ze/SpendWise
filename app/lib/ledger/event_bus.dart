import 'dart:async';

import 'package:domain/domain.dart';

class EventBus {
  final StreamController<List<LedgerChange>> _controller =
      StreamController<List<LedgerChange>>.broadcast(sync: true);

  void publish(List<LedgerChange> changes) {
    if (changes.isEmpty) return;

    var published = changes;
    assert(() {
      published = List<LedgerChange>.unmodifiable(changes);
      return true;
    }(), 'Freezes published changes in debug builds.');

    _controller.add(published);
  }

  Stream<List<LedgerChange>> subscribe() => _controller.stream;

  Future<void> dispose() => _controller.close();
}

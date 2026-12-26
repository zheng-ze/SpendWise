import 'dart:async';

class FlowAbort {
  bool requested = false;

  Future<void> guard(Future<void> Function() body) =>
      runZoned(body, zoneValues: {FlowAbort: this});

  static void check() {
    final abort = Zone.current[FlowAbort];
    if (abort is FlowAbort && abort.requested) {
      throw TimeoutException('The flow was abandoned after its time limit');
    }
  }
}

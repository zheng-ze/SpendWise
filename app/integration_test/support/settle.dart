import 'package:flutter_test/flutter_test.dart';

import 'flow_abort.dart';

const _frameInterval = Duration(milliseconds: 100);
const _settleTimeout = Duration(seconds: 20);
const _waitAttempts = 100;

extension Settling on WidgetTester {
  Future<void> settle() async {
    FlowAbort.check();
    await pumpAndSettle(
      _frameInterval,
      EnginePhase.sendSemanticsUpdate,
      _settleTimeout,
    );
  }

  Future<void> waitFor(Finder finder) async {
    for (var attempt = 0; attempt < _waitAttempts; attempt++) {
      if (finder.evaluate().isNotEmpty) break;
      await pump(_frameInterval);
    }
    expect(finder, findsWidgets);
    await settle();
  }
}

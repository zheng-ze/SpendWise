import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flow_abort.dart';

const _frameInterval = Duration(milliseconds: 16);
const _settleTimeout = Duration(seconds: 20);
const _waitTimeout = Duration(seconds: 10);
const _creatorChainLength = 8;

extension Settling on WidgetTester {
  Future<void> settle() async {
    FlowAbort.check();
    await pumpAndSettle(
      _frameInterval,
      EnginePhase.sendSemanticsUpdate,
      _settleTimeout,
    ).onError<FlutterError>(_throwWithAnimations);
  }

  Never _throwWithAnimations(FlutterError error, StackTrace stackTrace) {
    final callbacks = SchedulerBinding.instance.transientCallbackCount;
    final report = FlutterError.fromParts([
      ...error.diagnostics,
      ErrorDescription('Transient callbacks: $callbacks'),
      for (final owner in allStates.expand(_activeTickers))
        ErrorDescription(owner),
    ]);
    Error.throwWithStackTrace(report, stackTrace);
  }

  Iterable<String> _activeTickers(State state) {
    final element = state.context as Element;
    return state
        .toDiagnosticsNode()
        .getProperties()
        .map((property) => property.value)
        .expand((value) => value is Set<Ticker> ? value : [value])
        .whereType<Ticker>()
        .where((ticker) => ticker.isActive && !ticker.muted)
        .map((_) => element.debugGetCreatorChain(_creatorChainLength))
        .map((chain) => 'Active ticker: $chain');
  }

  Future<void> waitFor(Finder finder) async {
    final attempts =
        _waitTimeout.inMilliseconds ~/ _frameInterval.inMilliseconds;
    for (var attempt = 0; attempt < attempts; attempt++) {
      if (finder.evaluate().isNotEmpty) break;
      await pump(_frameInterval);
    }
    expect(finder, findsWidgets);
    await settle();
  }
}

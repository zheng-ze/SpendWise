import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/common/base/step_channel.dart';

// MARK: - StepRecorder
class StepRecorder<S> {
  StepRecorder(StepEmitter<S> emitter) {
    _subscription = emitter.steps.listen(steps.add);
    addTearDown(close);
  }

  final steps = <S>[];

  late final StepSubscription _subscription;

  S get single => steps.single;

  void close() => _subscription.close();
}

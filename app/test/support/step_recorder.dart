import 'package:spendwise/ui/common/base/step_channel.dart';

// MARK: - StepRecorder
class StepRecorder<S> {
  StepRecorder(StepEmitter<S> emitter) {
    _close = emitter.steps.listen(steps.add);
  }

  final steps = <S>[];

  late final void Function() _close;

  S get single => steps.single;

  void close() => _close();
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

class StepSubscription {
  StepSubscription(this._onClose);

  final void Function() _onClose;
  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    _onClose();
  }
}

class StepChannel<S> {
  final _controller = StreamController<S>.broadcast(sync: true);

  void emit(S step) => _controller.add(step);

  StepSubscription listen(void Function(S step) onStep) {
    final subscription = _controller.stream.listen(onStep);
    return StepSubscription(() => unawaited(subscription.cancel()));
  }
}

mixin StepEmitter<S> {
  final steps = StepChannel<S>();

  Ref get ref;

  void emitStep(S step) {
    if (!ref.mounted) return;
    steps.emit(step);
  }
}

typedef StepSource<S> = ProviderListenable<StepEmitter<S>>;

StepSubscription listenToSteps<S>(
  WidgetRef ref,
  StepSource<S> notifier,
  void Function(S step) onStep,
) => listenToStepsOn<S>(
  ref.listenManual<StepEmitter<S>>(notifier, (previous, next) {}),
  onStep,
);

StepSubscription listenToStepsOn<S>(
  ProviderSubscription<StepEmitter<S>> subscription,
  void Function(S step) onStep,
) {
  final channel = subscription.read().steps.listen(onStep);
  return StepSubscription(() {
    channel.close();
    subscription.close();
  });
}

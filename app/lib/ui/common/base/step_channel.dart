import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

// MARK: - StepChannel
class StepChannel<S> {
  final _controller = StreamController<S>.broadcast(sync: true);

  void emit(S step) => _controller.add(step);

  void Function() listen(void Function(S step) onStep) {
    final subscription = _controller.stream.listen(onStep);
    return () => unawaited(subscription.cancel());
  }
}

// MARK: - StepEmitter
mixin StepEmitter<S> {
  final steps = StepChannel<S>();

  Ref get ref;

  void emitStep(S step) {
    if (!ref.mounted) return;
    steps.emit(step);
  }
}

// MARK: - listenToSteps
void Function() listenToSteps<S, N extends StepEmitter<S>>(
  WidgetRef ref,
  ProviderListenable<N> notifier,
  void Function(S step) onStep,
) => listenToStepsOn<S, N>(
  ref.listenManual<N>(notifier, (previous, next) {}),
  onStep,
);

// The subscription keeps an autoDispose notifier alive; the returned closer ends both it and the channel listener.
void Function() listenToStepsOn<S, N extends StepEmitter<S>>(
  ProviderSubscription<N> subscription,
  void Function(S step) onStep,
) {
  final closeChannel = subscription.read().steps.listen(onStep);
  return () {
    closeChannel();
    subscription.close();
  };
}

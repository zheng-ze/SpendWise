import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:spendwise/ui/common/base/step_channel.dart';

// MARK: - StepListeningState
mixin StepListeningState<
  W extends ConsumerStatefulWidget,
  N extends StepEmitter<S>,
  S extends Object
>
    on ConsumerState<W> {
  ProviderListenable<N> get stepNotifier;

  void handleStep(S step);

  void Function()? _closeStepSubscription;

  @override
  void initState() {
    super.initState();
    _closeStepSubscription = listenToSteps<S, N>(ref, stepNotifier, handleStep);
  }

  @override
  void dispose() {
    _closeStepSubscription?.call();
    super.dispose();
  }
}

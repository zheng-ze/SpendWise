import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/step_channel.dart';

// MARK: - StepListeningState
mixin StepListeningState<W extends ConsumerStatefulWidget, S extends Object>
    on ConsumerState<W> {
  StepSource<S> get stepNotifier;

  void handleStep(S step);

  StepSubscription? _steps;

  @override
  void initState() {
    super.initState();
    _steps = listenToSteps<S>(ref, stepNotifier, handleStep);
  }

  @override
  void dispose() {
    _steps?.close();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/step_listening_state.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';

class FlowRootRoute extends AppPageRoute<void> {
  new({required super.builder});
}

abstract class FlowBase<S extends Object> extends ConsumerStatefulWidget {
  const new({super.key, this.onEnded, this.navigatorKey});

  final VoidCallback? onEnded;
  final GlobalKey<NavigatorState>? navigatorKey;
}

abstract class FlowBaseState<S extends Object, T extends FlowBase<S>>
    extends ConsumerState<T>
    with StepListeningState<T, S> {
  late final GlobalKey<NavigatorState> _navigatorKey =
      widget.navigatorKey ?? GlobalKey<NavigatorState>();

  BuildContext? get navigatorContext => _navigatorKey.currentContext;

  bool get showsOwnBackButton => widget.onEnded != null;

  Future<void> goBack() async {
    final popped = await _navigatorKey.currentState?.maybePop() ?? false;
    if (!popped) widget.onEnded?.call();
  }

  void handleStepIn(BuildContext navigatorContext, S step);

  Widget buildRoot(BuildContext context);

  @override
  void handleStep(S step) {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    handleStepIn(context, step);
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator(
      key: _navigatorKey,
      onGenerateInitialRoutes: (_, _) => [
        FlowRootRoute(builder: (_) => buildRoot(context)),
      ],
    );

    return NavigatorPopHandler(
      onPopWithResult: (_) => unawaited(goBack()),
      child: navigator,
    );
  }
}

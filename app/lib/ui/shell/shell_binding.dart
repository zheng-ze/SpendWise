import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/shell/app_lifecycle_observer.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

const _missingScopeMessage =
    'ShellLayoutMode.of() was called with a context that has no '
    'ShellLayoutModeScope ancestor.';

class ShellLayoutModeScope extends InheritedWidget {
  const ShellLayoutModeScope({
    super.key,
    required this.mode,
    required super.child,
  });

  final ShellLayoutMode mode;

  static ShellLayoutMode of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ShellLayoutModeScope>();
    if (scope == null) throw FlutterError(_missingScopeMessage);
    return scope.mode;
  }

  static ShellLayoutMode? maybeOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ShellLayoutModeScope>();
    return scope?.mode;
  }

  @override
  bool updateShouldNotify(ShellLayoutModeScope oldWidget) =>
      mode != oldWidget.mode;
}

class ShellWindowBinding extends StatelessWidget {
  const ShellWindowBinding({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final windowSize = MediaQuery.sizeOf(context);
    return ProviderScope(
      overrides: [shellWindowSizeProvider.overrideWithValue(windowSize)],
      child: _ShellLayoutModePublisher(child: child),
    );
  }
}

class _ShellLayoutModePublisher extends ConsumerWidget {
  const _ShellLayoutModePublisher({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(shellLayoutModeProvider);
    return ShellLayoutModeScope(
      mode: mode,
      child: child ?? const SizedBox.shrink(),
    );
  }
}

Widget buildShellAppContent(BuildContext context, Widget? child) {
  return AppLifecycleObserver(child: ShellWindowBinding(child: child));
}

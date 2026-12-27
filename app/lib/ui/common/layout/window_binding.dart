import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';

class WindowBinding extends StatelessWidget {
  const new({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final windowSize = MediaQuery.sizeOf(context);
    return ProviderScope(
      overrides: [windowSizeProvider.overrideWithValue(windowSize)],
      child: _LayoutModePublisher(child: child),
    );
  }
}

class _LayoutModePublisher extends ConsumerWidget {
  const new({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(layoutModeProvider);
    return LayoutModeScope(mode: mode, child: child ?? const SizedBox.shrink());
  }
}

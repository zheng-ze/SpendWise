import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

enum ShellDestination { overview, history, money, settings }

enum ShellLayoutMode { phone, open, desktop }

typedef ShellPlatformFacts = ({bool isWeb, TargetPlatform targetPlatform});

const openModeMinWidth = 600.0;
const openModeMinHeight = 480.0;

ShellLayoutMode resolveShellLayoutMode({
  required bool isWeb,
  required TargetPlatform targetPlatform,
  required Size windowSize,
}) {
  if (isWeb) return ShellLayoutMode.desktop;
  switch (targetPlatform) {
    case TargetPlatform.iOS:
    case TargetPlatform.android:
      if (windowSize.width >= openModeMinWidth &&
          windowSize.height >= openModeMinHeight) {
        return ShellLayoutMode.open;
      }
      return ShellLayoutMode.phone;
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return ShellLayoutMode.desktop;
  }
}

final shellPlatformProvider = Provider<ShellPlatformFacts>(
  (ref) => (isWeb: kIsWeb, targetPlatform: defaultTargetPlatform),
);

final shellWindowSizeProvider = Provider<Size>((ref) => Size.zero);

final shellLayoutModeProvider = Provider<ShellLayoutMode>((ref) {
  final platform = ref.watch(shellPlatformProvider);
  return resolveShellLayoutMode(
    isWeb: platform.isWeb,
    targetPlatform: platform.targetPlatform,
    windowSize: ref.watch(shellWindowSizeProvider),
  );
}, dependencies: [shellPlatformProvider, shellWindowSizeProvider]);

final selectedDestinationProvider = StateProvider<ShellDestination>(
  (ref) => ShellDestination.overview,
);

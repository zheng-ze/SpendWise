import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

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

final shellPlatformProvider = Provider.autoDispose<ShellPlatformFacts>(
  (ref) => (isWeb: kIsWeb, targetPlatform: defaultTargetPlatform),
);

final shellWindowSizeProvider = Provider.autoDispose<Size>((ref) => Size.zero);

final shellLayoutModeProvider = Provider.autoDispose<ShellLayoutMode>((ref) {
  final platform = ref.watch(shellPlatformProvider);
  return resolveShellLayoutMode(
    isWeb: platform.isWeb,
    targetPlatform: platform.targetPlatform,
    windowSize: ref.watch(shellWindowSizeProvider),
  );
}, dependencies: [shellPlatformProvider, shellWindowSizeProvider]);

class SelectedDestinationNotifier
    extends ValueSelectionNotifier<ShellDestination> {
  @override
  ShellDestination initial() => ShellDestination.overview;
}

final selectedDestinationProvider =
    NotifierProvider.autoDispose<SelectedDestinationNotifier, ShellDestination>(
      SelectedDestinationNotifier.new,
    );

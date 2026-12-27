import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/platform_info.dart';

enum LayoutMode { phone, open, desktop }

const openModeMinWidth = 600.0;
const openModeMinHeight = 480.0;

LayoutMode resolveLayoutMode({
  required bool isWeb,
  required TargetPlatform targetPlatform,
  required Size windowSize,
}) {
  if (isWeb) return LayoutMode.desktop;
  switch (targetPlatform) {
    case TargetPlatform.iOS:
    case TargetPlatform.android:
      if (windowSize.width >= openModeMinWidth &&
          windowSize.height >= openModeMinHeight) {
        return LayoutMode.open;
      }
      return LayoutMode.phone;
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return LayoutMode.desktop;
  }
}

final Provider<Size> windowSizeProvider = Provider.autoDispose<Size>(
  (ref) => Size.zero,
);

final Provider<LayoutMode> layoutModeProvider =
    Provider.autoDispose<LayoutMode>((ref) {
      final platform = ref.watch(platformInfoProvider);
      return resolveLayoutMode(
        isWeb: platform.isWeb,
        targetPlatform: platform.targetPlatform,
        windowSize: ref.watch(windowSizeProvider),
      );
    }, dependencies: [platformInfoProvider, windowSizeProvider]);

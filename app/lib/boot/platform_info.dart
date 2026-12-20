import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlatformInfo {
  const PlatformInfo({required this.isWeb, required this.targetPlatform});

  PlatformInfo.current()
    : this(isWeb: kIsWeb, targetPlatform: defaultTargetPlatform);

  final bool isWeb;

  final TargetPlatform targetPlatform;

  bool get isIOS => targetPlatform == TargetPlatform.iOS;

  bool get isAndroid => targetPlatform == TargetPlatform.android;

  bool get isApple => switch (targetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => true,
    TargetPlatform.android ||
    TargetPlatform.fuchsia ||
    TargetPlatform.linux ||
    TargetPlatform.windows => false,
  };
}

final platformInfoProvider = Provider.autoDispose<PlatformInfo>(
  (ref) => PlatformInfo.current(),
);

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/platform_info.dart';

PlatformInfo _on(TargetPlatform platform) =>
    PlatformInfo(isWeb: false, targetPlatform: platform);

void main() {
  test('only iOS is iOS and only Android is Android', () {
    for (final platform in TargetPlatform.values) {
      expect(_on(platform).isIOS, platform == TargetPlatform.iOS);
      expect(_on(platform).isAndroid, platform == TargetPlatform.android);
    }
  });

  test('iOS and macOS are Apple platforms and the rest are not', () {
    const apple = {TargetPlatform.iOS, TargetPlatform.macOS};
    for (final platform in TargetPlatform.values) {
      expect(_on(platform).isApple, apple.contains(platform));
    }
  });

  test('current follows the framework target platform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    expect(PlatformInfo.current().targetPlatform, TargetPlatform.iOS);
  });

  test(
    'the provider defaults to the current platform and can be overridden',
    () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(platformInfoProvider).isAndroid, isTrue);

      final overridden = ProviderContainer(
        overrides: [
          platformInfoProvider.overrideWithValue(_on(TargetPlatform.linux)),
        ],
      );
      addTearDown(overridden.dispose);

      expect(overridden.read(platformInfoProvider).isAndroid, isFalse);
    },
  );
}

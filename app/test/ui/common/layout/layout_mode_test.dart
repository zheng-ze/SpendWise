import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

const _openSize = Size(600, 480);

PlatformInfo _facts(TargetPlatform platform, {bool isWeb = false}) =>
    PlatformInfo(isWeb: isWeb, targetPlatform: platform);

void main() {
  setUp(() {
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('resolveLayoutMode', () {
    test('mobile platforms resolve to phone or open by window size', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        expect(
          resolveLayoutMode(
            isWeb: false,
            targetPlatform: platform,
            windowSize: Size.zero,
          ),
          LayoutMode.phone,
        );
        expect(
          resolveLayoutMode(
            isWeb: false,
            targetPlatform: platform,
            windowSize: _openSize,
          ),
          LayoutMode.open,
        );
      }
    });

    test('width below its threshold rejects an otherwise open window', () {
      expect(
        resolveLayoutMode(
          isWeb: false,
          targetPlatform: TargetPlatform.iOS,
          windowSize: const Size(599, 480),
        ),
        LayoutMode.phone,
      );
    });

    test('height below its threshold rejects an otherwise open window', () {
      expect(
        resolveLayoutMode(
          isWeb: false,
          targetPlatform: TargetPlatform.iOS,
          windowSize: const Size(600, 479),
        ),
        LayoutMode.phone,
      );
    });

    test('the open thresholds are inclusive', () {
      expect(
        resolveLayoutMode(
          isWeb: false,
          targetPlatform: TargetPlatform.android,
          windowSize: _openSize,
        ),
        LayoutMode.open,
      );
    });

    test('native desktop platforms resolve to desktop', () {
      for (final platform in [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.fuchsia,
      ]) {
        expect(
          resolveLayoutMode(
            isWeb: false,
            targetPlatform: platform,
            windowSize: _openSize,
          ),
          LayoutMode.desktop,
        );
      }
    });

    test('web takes precedence over mobile platform and window size', () {
      expect(
        resolveLayoutMode(
          isWeb: true,
          targetPlatform: TargetPlatform.iOS,
          windowSize: _openSize,
        ),
        LayoutMode.desktop,
      );
    });
  });

  group('layoutModeProvider', () {
    test('Size.zero defaults mobile to phone and desktop to desktop', () {
      final mobile = ProviderContainer(
        overrides: [
          platformInfoProvider.overrideWithValue(_facts(TargetPlatform.iOS)),
        ],
      );
      addTearDown(mobile.dispose);
      expect(mobile.read(layoutModeProvider), LayoutMode.phone);

      final desktop = ProviderContainer(
        overrides: [
          platformInfoProvider.overrideWithValue(_facts(TargetPlatform.macOS)),
        ],
      );
      addTearDown(desktop.dispose);
      expect(desktop.read(layoutModeProvider), LayoutMode.desktop);

      final web = ProviderContainer(
        overrides: [
          platformInfoProvider.overrideWithValue(
            _facts(TargetPlatform.iOS, isWeb: true),
          ),
        ],
      );
      addTearDown(web.dispose);
      expect(web.read(layoutModeProvider), LayoutMode.desktop);
    });

    test('an explicit unbound window-size override feeds the resolver', () {
      final container = ProviderContainer(
        overrides: [
          platformInfoProvider.overrideWithValue(_facts(TargetPlatform.iOS)),
          windowSizeProvider.overrideWithValue(_openSize),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(layoutModeProvider), LayoutMode.open);
    });

    test('platform classification is fixed for the container lifetime', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(layoutModeProvider), LayoutMode.phone);

      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(container.read(layoutModeProvider), LayoutMode.phone);
    });
  });
}

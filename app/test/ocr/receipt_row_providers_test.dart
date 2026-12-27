import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/ocr/receipt_row_providers.dart';

bool _available({required TargetPlatform platform, required bool enabled}) {
  final container = ProviderContainer.test(
    overrides: [
      platformInfoProvider.overrideWithValue(
        PlatformInfo(isWeb: false, targetPlatform: platform),
      ),
      scanStripEnabledProvider.overrideWithValue(enabled),
    ],
  );
  return container.read(receiptRowAvailableProvider);
}

void main() {
  test('follows the scan strip setting on a supported platform', () {
    expect(_available(platform: TargetPlatform.iOS, enabled: true), isTrue);
    expect(_available(platform: TargetPlatform.iOS, enabled: false), isFalse);
  });

  test('is off on an unsupported platform', () {
    expect(_available(platform: TargetPlatform.linux, enabled: true), isFalse);
  });
}

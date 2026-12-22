import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:ocr/ocr.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ocr/document_scanner_selection.dart';

const _ios = PlatformInfo(isWeb: false, targetPlatform: TargetPlatform.iOS);
const _android = PlatformInfo(
  isWeb: false,
  targetPlatform: TargetPlatform.android,
);
const _desktop = PlatformInfo(
  isWeb: false,
  targetPlatform: TargetPlatform.linux,
);

void main() {
  group('selectDocumentScanner', () {
    test('picks a scanner on iOS', () async {
      final scanner = await selectDocumentScanner(platform: _ios);

      expect(scanner, isA<DocumentScannerChannel>());
    });

    group('Android', () {
      test(
        'returns null when the device fails the eligibility check',
        () async {
          final scanner = await selectDocumentScanner(
            platform: _android,
            isAndroidScannerEligible: () async => false,
          );

          expect(scanner, isNull);
        },
      );

      test('returns a scanner when the device is eligible', () async {
        final scanner = await selectDocumentScanner(
          platform: _android,
          isAndroidScannerEligible: () async => true,
        );

        expect(scanner, isA<DocumentScannerChannel>());
      });
    });

    test(
      'does not evaluate Android eligibility when iOS is selected',
      () async {
        var eligibleCalled = false;
        final scanner = await selectDocumentScanner(
          platform: _ios,
          isAndroidScannerEligible: () async {
            eligibleCalled = true;
            return false;
          },
        );

        expect(scanner, isA<DocumentScannerChannel>());
        expect(eligibleCalled, isFalse);
      },
    );

    test('has no scanner on an unrecognized platform', () async {
      final scanner = await selectDocumentScanner(platform: _desktop);

      expect(scanner, isNull);
    });
  });
}

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:ocr/ocr.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ocr/receipt_recognizer_selection.dart';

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
  group('receiptTextReadingSupported', () {
    test('is true on iOS and android', () {
      expect(receiptTextReadingSupported(platform: _ios), isTrue);
      expect(receiptTextReadingSupported(platform: _android), isTrue);
    });

    test('is false on every other platform', () {
      expect(receiptTextReadingSupported(platform: _desktop), isFalse);
    });
  });

  group('selectRecognizer', () {
    test('returns the injected vision recognizer on iOS', () {
      final fakeVision = FakeTextRecognizer();

      final recognizer = selectRecognizer(
        platform: _ios,
        visionFactory: () => fakeVision,
      );

      expect(recognizer, same(fakeVision));
    });

    test('returns the injected android recognizer on android', () {
      final fakeAndroid = FakeTextRecognizer();

      final recognizer = selectRecognizer(
        platform: _android,
        androidFactory: () => fakeAndroid,
      );

      expect(recognizer, same(fakeAndroid));
    });

    test('returns null when neither iOS nor android is selected', () {
      final recognizer = selectRecognizer(platform: _desktop);

      expect(recognizer, isNull);
    });
  });
}

class FakeTextRecognizer extends TextRecognizer {
  @override
  Future<RecognizedText> recognize(RecognizableImage image) =>
      throw UnimplementedError();

  @override
  Future<void> dispose() => throw UnimplementedError();
}

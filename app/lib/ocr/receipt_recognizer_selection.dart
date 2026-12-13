import 'package:flutter/foundation.dart';
import 'package:ocr/ocr.dart';

import 'platform_adapter_selection.dart';

// MARK: - Factory

typedef TextRecognizerFactory = TextRecognizer Function();

// MARK: - Selection

bool receiptTextReadingSupported({bool? isIOS, bool? isAndroid}) =>
    (isIOS ?? defaultTargetPlatform == TargetPlatform.iOS) ||
    (isAndroid ?? defaultTargetPlatform == TargetPlatform.android);

TextRecognizer? selectRecognizer({
  bool? isIOS,
  bool? isAndroid,
  TextRecognizerFactory visionFactory = VisionTextRecognizer.new,
  TextRecognizerFactory androidFactory = AndroidTextRecognizer.new,
}) {
  return selectPlatformAdapter<TextRecognizer>(<TextRecognizer? Function()>[
    () => (isIOS ?? defaultTargetPlatform == TargetPlatform.iOS)
        ? visionFactory()
        : null,
    () => (isAndroid ?? defaultTargetPlatform == TargetPlatform.android)
        ? androidFactory()
        : null,
  ]);
}

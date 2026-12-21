import 'package:ocr/ocr.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ocr/platform_adapter_selection.dart';

typedef TextRecognizerFactory = TextRecognizer Function();

bool receiptTextReadingSupported({PlatformInfo? platform}) {
  final info = platform ?? PlatformInfo.current();
  return info.isIOS || info.isAndroid;
}

TextRecognizer? selectRecognizer({
  PlatformInfo? platform,
  TextRecognizerFactory visionFactory = VisionTextRecognizer.new,
  TextRecognizerFactory androidFactory = AndroidTextRecognizer.new,
}) {
  final info = platform ?? PlatformInfo.current();
  return selectPlatformAdapter<TextRecognizer>(<TextRecognizer? Function()>[
    () => info.isIOS ? visionFactory() : null,
    () => info.isAndroid ? androidFactory() : null,
  ]);
}

import 'package:flutter/services.dart';
import 'package:ocr/src/recognizable_image.dart';
import 'package:ocr/src/recognized_line.dart';
import 'package:ocr/src/recognized_line_bounds.dart';
import 'package:ocr/src/recognized_text.dart';
import 'package:ocr/src/text_recognition_failure.dart';
import 'package:ocr/src/text_recognizer.dart';
import 'package:ocr/src/vision/vision_engine.dart';

class VisionTextRecognizer implements TextRecognizer {
  VisionTextRecognizer({VisionEngine? engine})
    : _engine = engine ?? PluginVisionEngine();

  final VisionEngine _engine;

  @override
  Future<RecognizedText> recognize(RecognizableImage image) async {
    try {
      final result = await _engine.recognizeText(image.bytes);
      return _toRecognizedText(result);
    } on PlatformException catch (error) {
      throw TextRecognitionFailure('Vision: $error');
    } on MissingPluginException catch (error) {
      throw TextRecognitionFailure('Vision: $error');
    }
  }

  @override
  Future<void> dispose() async {}
}

RecognizedText _toRecognizedText(List<Map<Object?, Object?>> result) {
  final lines = <RecognizedLine>[
    for (final entry in result) _toRecognizedLine(entry),
  ];
  return RecognizedText(lines);
}

RecognizedLine _toRecognizedLine(Map<Object?, Object?> entry) {
  if (entry case {
    'text': final String text,
    'confidence': final double confidence,
    'top': final double top,
    'bottom': final double bottom,
    'left': final double left,
    'right': final double right,
  }) {
    return RecognizedLine(
      text: text,
      bounds: RecognizedLineBounds(
        top: top,
        bottom: bottom,
        left: left,
        right: right,
      ),
      confidence: confidence,
      recognizedLanguages: const [],
    );
  }
  throw TextRecognitionFailure('Vision: malformed line $entry');
}

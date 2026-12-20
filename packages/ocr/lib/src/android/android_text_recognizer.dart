import 'package:flutter/services.dart';

import '../recognizable_image.dart';
import '../recognized_line.dart';
import '../recognized_line_bounds.dart';
import '../recognized_text.dart';
import '../text_recognition_failure.dart';
import '../text_recognizer.dart';
import 'android_engine.dart';

class AndroidTextRecognizer implements TextRecognizer {
  AndroidTextRecognizer({AndroidEngine? engine})
    : _engine = engine ?? PluginAndroidEngine();

  final AndroidEngine _engine;

  @override
  Future<RecognizedText> recognize(RecognizableImage image) async {
    try {
      final result = await _engine.recognizeText(image.bytes);
      return _toRecognizedText(result);
    } on PlatformException catch (error) {
      throw TextRecognitionFailure('ML Kit: $error');
    } on MissingPluginException catch (error) {
      throw TextRecognitionFailure('ML Kit: $error');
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
      confidence: switch (entry['confidence']) {
        final double confidence => confidence,
        _ => null,
      },
      recognizedLanguages: switch (entry['language']) {
        final String language => [language],
        _ => const [],
      },
    );
  }
  throw TextRecognitionFailure('ML Kit: malformed line $entry');
}

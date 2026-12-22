import 'package:flutter/services.dart';
import 'package:ocr/src/text_recognition_failure.dart';

abstract class AndroidEngine {
  Future<List<Map<Object?, Object?>>> recognizeText(Uint8List imageBytes);
}

class PluginAndroidEngine implements AndroidEngine {
  static const MethodChannel _channel = MethodChannel(
    'spendwise/android_text_recognizer',
  );

  @override
  Future<List<Map<Object?, Object?>>> recognizeText(
    Uint8List imageBytes,
  ) async {
    final result = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'recognizeText',
      imageBytes,
    );
    if (result == null) {
      throw const TextRecognitionFailure(
        'Android text-recognition channel returned null',
      );
    }
    return result;
  }
}

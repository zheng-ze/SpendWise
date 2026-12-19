import 'package:flutter/services.dart';

abstract class VisionEngine {
  Future<List<Map<Object?, Object?>>> recognizeText(Uint8List imageBytes);
}

class PluginVisionEngine implements VisionEngine {
  static const MethodChannel _channel = MethodChannel(
    'spendwise/vision_text_recognizer',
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
      throw StateError('Vision channel returned null');
    }
    return result;
  }
}

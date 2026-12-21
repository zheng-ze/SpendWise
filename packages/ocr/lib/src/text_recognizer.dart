import 'package:ocr/src/recognizable_image.dart';
import 'package:ocr/src/recognized_text.dart';

abstract class TextRecognizer {
  Future<RecognizedText> recognize(RecognizableImage image);

  Future<void> dispose();
}

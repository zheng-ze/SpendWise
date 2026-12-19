import 'recognizable_image.dart';
import 'recognized_text.dart';

abstract class TextRecognizer {
  Future<RecognizedText> recognize(RecognizableImage image);

  Future<void> dispose();
}

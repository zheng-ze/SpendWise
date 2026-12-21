import 'package:meta/meta.dart';
import 'package:ocr/src/recognized_line_bounds.dart';
import 'package:ocr/src/same_double.dart';

@immutable
class RecognizedLine {
  RecognizedLine({
    required this.text,
    this.bounds,
    this.confidence,
    List<String> recognizedLanguages = const [],
  }) : recognizedLanguages = List.unmodifiable(recognizedLanguages);

  final String text;
  final RecognizedLineBounds? bounds;

  final double? confidence;

  final List<String> recognizedLanguages;

  @override
  bool operator ==(Object other) {
    return other is RecognizedLine &&
        other.text == text &&
        other.bounds == bounds &&
        sameDouble(other.confidence, confidence) &&
        _listEquals(other.recognizedLanguages, recognizedLanguages);
  }

  @override
  int get hashCode => Object.hash(
    text,
    bounds,
    confidence,
    Object.hashAll(recognizedLanguages),
  );

  @override
  String toString() => 'RecognizedLine($text)';
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

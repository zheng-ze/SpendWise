import 'package:meta/meta.dart';
import 'package:ocr/src/same_double.dart';

@immutable
class RecognizedLineBounds {
  const RecognizedLineBounds({
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
  });

  final double top;
  final double bottom;
  final double left;
  final double right;

  double get height => bottom - top;

  @override
  bool operator ==(Object other) {
    return other is RecognizedLineBounds &&
        sameDouble(other.top, top) &&
        sameDouble(other.bottom, bottom) &&
        sameDouble(other.left, left) &&
        sameDouble(other.right, right);
  }

  @override
  int get hashCode => Object.hash(top, bottom, left, right);

  @override
  String toString() => 'RecognizedLineBounds($left, $top, $right, $bottom)';
}

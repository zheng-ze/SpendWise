import 'package:meta/meta.dart';

@immutable
class TextRecognitionFailure implements Exception {
  const TextRecognitionFailure(this.message);

  final String message;

  @override
  bool operator ==(Object other) {
    return other is TextRecognitionFailure && other.message == message;
  }

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'TextRecognitionFailure: $message';
}

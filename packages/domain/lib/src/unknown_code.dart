final class UnknownCode implements Exception {
  const UnknownCode(this.code, this.type);

  final int code;

  final String type;

  @override
  String toString() => 'Unknown $type code: $code';
}

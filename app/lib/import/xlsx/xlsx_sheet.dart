final class XlsxSheet {
  const new({required this.rows, required this.date1904});

  final List<List<String>> rows;

  final bool date1904;
}

final class XlsxReadFailure implements Exception {
  const new(this.message, {this.cause});

  final String message;

  final Object? cause;

  @override
  String toString() => 'XlsxReadFailure: $message';
}

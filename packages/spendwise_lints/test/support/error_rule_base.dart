import 'path_rule_base.dart';

export 'path_rule_base.dart';

const errorStubs = '''
class StateError extends Error {
  StateError(String message);
}

class ArgumentError extends Error {
  ArgumentError(String message);
  ArgumentError.value(Object? value, String name, String message);
}

class UnsupportedError extends Error {
  UnsupportedError(String message);
}

class FormatException implements Exception {
  FormatException(String message);
}

''';

abstract class ErrorRuleTest extends PathRuleTest {
  @override
  String get preamble => errorStubs;
}

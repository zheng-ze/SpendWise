import 'package:domain/domain.dart';

final class InvalidAnalysisInput implements Exception {
  const InvalidAnalysisInput(this.value, this.name, this.message);

  final Object? value;

  final String name;

  final String message;

  @override
  String toString() => 'Invalid $name (${nullableText(value)}): $message';
}

final class InconsistentLedger implements Exception {
  const InconsistentLedger(this.message);

  final String message;

  @override
  String toString() => 'Inconsistent ledger: $message';
}

import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';

const _moneyTypeNames = {'Decimal', 'Rational'};
const _moneyLibraries = ['package:decimal/', 'package:rational/'];

bool isMoneyType(DartType? type) {
  final bounded = boundedType(type);
  if (bounded is! InterfaceType) return false;
  if (!_moneyTypeNames.contains(bounded.element.name)) return false;
  final uri = bounded.element.library.uri.toString();
  return _moneyLibraries.any(uri.startsWith);
}

bool isDoubleType(DartType? type) => type != null && type.isDartCoreDouble;

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';

const _moneyTypeNames = {'Decimal', 'Rational'};
const _moneyLibraries = ['package:decimal/', 'package:rational/'];
const _libSegment = '/lib/';
const _testSegment = '/test/';
const _generatedSuffix = '.g.dart';

bool isMoneyType(DartType? type) {
  final bounded = boundedType(type);
  if (bounded is! InterfaceType) return false;
  if (!_moneyTypeNames.contains(bounded.element.name)) return false;
  final uri = bounded.element.library.uri.toString();
  return _moneyLibraries.any(uri.startsWith);
}

bool isDoubleType(DartType? type) => type != null && type.isDartCoreDouble;

bool isCheckedFile(String path) =>
    (path.contains(_libSegment) || path.contains(_testSegment)) &&
    !path.endsWith(_generatedSuffix);

bool isProductionFile(String path) =>
    path.contains(_libSegment) && !path.endsWith(_generatedSuffix);

bool pathInAny(String path, List<String> seams) => seams.any(path.contains);

const _uiRoots = ['app/lib/ui/'];

bool isUiProductionFile(String path) =>
    isProductionFile(path) && pathInAny(path, _uiRoots);

Expression? namedArgumentOf(ArgumentList arguments, String name) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument.argumentExpression;
    }
  }
  return null;
}

bool hasNamedArgument(MethodInvocation node, String name) =>
    namedArgumentOf(node.argumentList, name) != null;

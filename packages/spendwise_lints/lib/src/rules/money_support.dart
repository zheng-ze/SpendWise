import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

const _moneyTypeNames = {'Decimal', 'Rational'};
const _moneyLibraries = ['package:decimal/', 'package:rational/'];
const _libSegment = '/lib/';
const _testSegment = '/test/';
const _generatedSuffix = '.g.dart';

/// True for `Decimal` and for the `Rational` that `Decimal./` returns.
bool isMoneyType(DartType? type) {
  if (type is! InterfaceType) return false;
  if (!_moneyTypeNames.contains(type.element.name)) return false;
  final uri = type.element.library.uri.toString();
  return _moneyLibraries.any(uri.startsWith);
}

bool isDoubleType(DartType? type) => type != null && type.isDartCoreDouble;

/// Production and test code are both checked. Generated files are skipped.
bool isCheckedFile(String path) =>
    (path.contains(_libSegment) || path.contains(_testSegment)) &&
    !path.endsWith(_generatedSuffix);

bool pathInAny(String path, List<String> seams) => seams.any(path.contains);

bool hasNamedArgument(MethodInvocation node, String name) =>
    node.argumentList.arguments.any(
      (argument) => argument is NamedArgument && argument.name.lexeme == name,
    );

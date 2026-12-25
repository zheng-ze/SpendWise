import 'package:analyzer/dart/ast/ast.dart';

import 'test_ast.dart';

const _whereMethods = {'firstWhere', 'lastWhere', 'singleWhere'};
const _regExpType = 'RegExp';

List<int> whereOrElseLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final call in source.calls)
      if (_whereMethods.contains(call.method)) ?call.named('orElse'),
  ]);
}

List<int> inlineRegExpLines(List<String> lines) => callLines(
  lines,
  (call) => _buildsRegExp(call) && !_initializesTopLevelFinal(call.node),
);

bool _buildsRegExp(Call call) =>
    call.callee == _regExpType || call.callee.endsWith('.$_regExpType');

bool _initializesTopLevelFinal(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionExpression) return false;
    if (parent is TopLevelVariableDeclaration) {
      return parent.variables.isFinal;
    }
  }
  return false;
}

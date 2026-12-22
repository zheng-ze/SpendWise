import 'package:analyzer/dart/ast/ast.dart';

import 'test_ast.dart';

const testCallees = {'test', 'testWidgets'};
final _assertionName = RegExp(r'^_?(expect|assert|verify)');

FunctionExpression? bodyOf(Call call) {
  for (final expression in call.positional) {
    if (expression is FunctionExpression) return expression;
  }
  return null;
}

List<(Call, FunctionExpression)> testBodies(ParsedSource source) => [
  for (final call in source.calls)
    if (testCallees.contains(call.callee))
      if (bodyOf(call) case final body?) (call, body),
];

bool isAssertion(Call call) => _assertionName.hasMatch(call.method);

List<Call> assertionsIn(AstNode node) => [
  for (final child in nodesWithin(node))
    if (callOf(child) case final call? when isAssertion(call)) call,
];

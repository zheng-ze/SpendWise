import 'package:analyzer/dart/ast/ast.dart';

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

bool isSetArgument(ArgumentList arguments, String name) {
  final value = namedArgumentOf(arguments, name);
  return value != null && value is! NullLiteral;
}

(Expression, SimpleIdentifier)? memberAccess(Expression? expression) =>
    switch (expression) {
      PrefixedIdentifier() => (expression.prefix, expression.identifier),
      PropertyAccess() => (expression.realTarget, expression.propertyName),
      _ => null,
    };

String? memberName(Expression? expression) => switch (expression) {
  SimpleIdentifier() => expression.name,
  PrefixedIdentifier() => expression.identifier.name,
  PropertyAccess() => expression.propertyName.name,
  DotShorthandPropertyAccess() => expression.propertyName.name,
  _ => null,
};

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

const _coreLibrary = 'dart:core';
const _errorName = 'Error';
const _debugAssertPrefix = 'debugAssert';

bool isCoreError(InterfaceType type) =>
    type.element.name == _errorName &&
    type.element.library.uri.toString() == _coreLibrary;

bool isErrorType(DartType? type) {
  if (type is! InterfaceType) return false;
  return isCoreError(type) || type.allSupertypes.any(isCoreError);
}

bool isDebugOnlyCondition(Expression condition) {
  if (condition is FunctionExpressionInvocation) {
    return condition.function is FunctionExpression;
  }
  if (condition is MethodInvocation) {
    return condition.methodName.name.startsWith(_debugAssertPrefix);
  }
  return false;
}

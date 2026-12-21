import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const typeCheckedRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
];

const mapperSeams = ['app/lib/persistence/mappers/'];

const _flutterLibraryPrefix = 'package:flutter/';
const _routeName = 'Route';
const _dartCoreLibrary = 'dart:core';

bool isTypeCheckedFile(String path) =>
    isProductionFile(path) && pathInAny(path, typeCheckedRoots);

bool isMapperFile(String path) => pathInAny(path, mapperSeams);

bool isIterableType(DartType? type) {
  if (type is! InterfaceType) return false;
  return type.isDartCoreIterable || type.allSupertypes.any(_isCoreIterable);
}

bool _isCoreIterable(InterfaceType type) => type.isDartCoreIterable;

bool isListType(DartType? type) {
  if (type is! InterfaceType) return false;
  return type.isDartCoreList || type.allSupertypes.any(_isCoreList);
}

bool _isCoreList(InterfaceType type) => type.isDartCoreList;

bool isCollectionType(DartType? type) =>
    type != null &&
    (type.isDartCoreList || type.isDartCoreSet || type.isDartCoreMap);

bool isPlainIterableType(DartType? type) =>
    type is InterfaceType &&
    type.isDartCoreIterable &&
    type.element.library.uri.toString() == _dartCoreLibrary;

bool isFlutterRouteType(DartType? type) {
  if (type is! InterfaceType) return false;
  return _isFlutterRoute(type) || type.allSupertypes.any(_isFlutterRoute);
}

bool _isFlutterRoute(InterfaceType type) =>
    type.element.name == _routeName &&
    type.element.library.uri.toString().startsWith(_flutterLibraryPrefix);

Expression unwrapParentheses(Expression expression) {
  var current = expression;
  while (current is ParenthesizedExpression) {
    current = current.expression;
  }
  return current;
}

class VariableDeclarationFinder extends RecursiveAstVisitor<void> {
  VariableDeclarationFinder(this.element);

  final Element element;
  VariableDeclaration? found;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (node.declaredFragment?.element == element) found = node;
    super.visitVariableDeclaration(node);
  }
}

VariableDeclaration? declarationIn(AstNode? scope, Element element) {
  final finder = VariableDeclarationFinder(element);
  scope?.accept(finder);
  return finder.found;
}

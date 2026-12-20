import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

import 'type_support.dart';

const _driftLibraryPrefix = 'package:drift/';
const _selectableName = 'Selectable';
const _databaseName = 'DatabaseConnectionUser';
const _transactionName = 'transaction';
const _batchName = 'batch';
const _limitName = 'limit';
const _maxHops = 8;

const _writeMethods = {
  'InsertStatement': {
    'insert',
    'insertReturning',
    'insertReturningOrNull',
    'insertOnConflictUpdate',
  },
  'UpdateStatement': {'write', 'writeReturning', 'replace'},
  'DeleteStatement': {'go', 'goAndReturn'},
};

bool _isDriftLibrary(Element element) =>
    element.library?.uri.toString().startsWith(_driftLibraryPrefix) ?? false;

bool _isDriftNamed(DartType? type, String name) {
  if (type is! InterfaceType) return false;
  final all = [type, ...type.allSupertypes];
  return all.any((t) => t.element.name == name && _isDriftLibrary(t.element));
}

bool isDriftSelectable(DartType? type) => _isDriftNamed(type, _selectableName);

bool _isDatabaseMember(MethodInvocation node, String name) {
  if (node.methodName.name != name) return false;
  final owner = node.methodName.element?.enclosingElement;
  return owner is InterfaceElement &&
      owner.name == _databaseName &&
      _isDriftLibrary(owner);
}

bool isDriftTransaction(MethodInvocation node) =>
    _isDatabaseMember(node, _transactionName);

bool isDriftBatch(MethodInvocation node) => _isDatabaseMember(node, _batchName);

bool isDriftWrite(MethodInvocation node) {
  final targetType = node.realTarget?.staticType;
  final name = node.methodName.name;
  final statementWrite = _writeMethods.entries.any(
    (entry) =>
        entry.value.contains(name) && _isDriftNamed(targetType, entry.key),
  );
  return statementWrite || isDriftBatch(node);
}

bool _isLimitCall(Expression section) =>
    section is MethodInvocation && section.methodName.name == _limitName;

Expression? _initializerOf(SimpleIdentifier node) {
  final element = node.element;
  if (element == null) return null;
  final scope = node.thisOrAncestorOfType<FunctionBody>();
  return declarationIn(scope, element)?.initializer;
}

bool hasLimit(Expression expression, [int hops = 0]) {
  if (hops > _maxHops) return false;
  final current = unwrapParentheses(expression);
  final next = hops + 1;
  return switch (current) {
    CascadeExpression() =>
      current.cascadeSections.any(_isLimitCall) ||
          hasLimit(current.target, next),
    MethodInvocation() =>
      current.methodName.name == _limitName ||
          _targetHasLimit(current.realTarget, next),
    SimpleIdentifier() => _targetHasLimit(_initializerOf(current), next),
    _ => false,
  };
}

bool _targetHasLimit(Expression? target, int hops) =>
    target != null && hasLimit(target, hops);

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'widget_support.dart';

const _freshKeys = {'UniqueKey', 'GlobalKey'};
const _valueKeys = {'ValueKey', 'Key', 'ObjectKey', 'PageStorageKey'};
const _buildName = 'build';
const _indexed = 'indexed';
const _builderArguments = {'itemBuilder', 'separatorBuilder'};
const _firstIndexCallbacks = {'generate', 'mapIndexed'};
const _builderIndexPosition = 1;

class BannedUnstableKey extends AnalysisRule {
  BannedUnstableKey()
    : super(
        name: 'widg_7',
        description:
            'A key created in build or taken from a list position changes '
            'identity on rebuild or reorder, so the element loses its state.',
      );

  static const LintCode code = LintCode(
    'widg_7',
    'WIDG-7: UniqueKey() or GlobalKey() created in build, and an index-based '
        'key, are banned',
    correctionMessage: 'Use a stable ValueKey of the item id.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

bool _insideBuild(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme == _buildName;
    if (parent is FunctionDeclaration) return false;
  }
  return false;
}

String? _firstName(FormalParameterList? parameters, int position) {
  final list = parameters?.parameters;
  if (list == null || list.length <= position) return null;
  return list[position].name?.lexeme;
}

String? _callbackIndexName(FunctionExpression function) {
  final parent = function.parent;
  if (parent is NamedArgument &&
      _builderArguments.contains(parent.name.lexeme)) {
    return _firstName(function.parameters, _builderIndexPosition);
  }
  final call = parent is ArgumentList ? parent.parent : null;
  if (call is MethodInvocation &&
      _firstIndexCallbacks.contains(call.methodName.name)) {
    return _firstName(function.parameters, 0);
  }
  return null;
}

bool _isIndexedIterable(Expression iterable) => switch (iterable) {
  PrefixedIdentifier() => iterable.identifier.name == _indexed,
  PropertyAccess() => iterable.propertyName.name == _indexed,
  _ => false,
};

ForLoopParts? _loopParts(AstNode node) => switch (node) {
  ForElement() => node.forLoopParts,
  ForStatement() => node.forLoopParts,
  _ => null,
};

Iterable<String> _loopNames(AstNode node) sync* {
  final loop = _loopParts(node);
  if (loop is ForPartsWithDeclarations) {
    for (final variable in loop.variables.variables) {
      if (variable.initializer?.staticType?.isDartCoreInt ?? false) {
        yield variable.name.lexeme;
      }
    }
  }
  if (loop is ForEachPartsWithPattern && _isIndexedIterable(loop.iterable)) {
    final pattern = loop.pattern;
    if (pattern is! RecordPattern || pattern.fields.isEmpty) return;
    final first = pattern.fields.first.pattern;
    if (first is DeclaredVariablePattern) yield first.name.lexeme;
  }
}

Set<String> _indexNames(AstNode node) {
  final names = <String>{};
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    names.addAll(_loopNames(parent));
    if (parent is FunctionExpression) {
      final name = _callbackIndexName(parent);
      if (name != null) names.add(name);
    }
  }
  return names;
}

class _IndexUse extends RecursiveAstVisitor<void> {
  _IndexUse(this.names);

  final Set<String> names;
  bool found = false;

  /// `ids[index]` is the item behind the position, so only the target counts.
  @override
  void visitIndexExpression(IndexExpression node) => node.target?.accept(this);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (names.contains(node.name) &&
        (node.staticType?.isDartCoreInt ?? false)) {
      found = true;
    }
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = createdClassName(node);
    if (_freshKeys.contains(name) && _insideBuild(node)) {
      rule.reportAtNode(node.constructorName);
    }
    if (_valueKeys.contains(name) && _usesIndex(node)) {
      rule.reportAtNode(node.constructorName);
    }
  }

  bool _usesIndex(InstanceCreationExpression node) {
    final names = _indexNames(node);
    if (names.isEmpty) return false;
    final use = _IndexUse(names);
    node.argumentList.accept(use);
    return use.found;
  }
}

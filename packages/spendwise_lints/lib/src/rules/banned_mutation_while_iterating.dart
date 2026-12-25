import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _forEachName = 'forEach';
const _thisPrefix = 'this.';
const _keysView = 'keys';
const _entriesView = 'entries';
const _entryKey = '.key';
const Set<String> _lazyViews = {_keysView, 'values', _entriesView, 'reversed'};
const _lazyMethods = {
  'where',
  'map',
  'skip',
  'skipWhile',
  'take',
  'takeWhile',
  'whereType',
  'expand',
  'followedBy',
};
const _keyKeepingMethods = {'where', 'skip', 'skipWhile', 'take', 'takeWhile'};
const _mutators = {
  'add',
  'addAll',
  'addEntries',
  'clear',
  'insert',
  'insertAll',
  'putIfAbsent',
  'remove',
  'removeAt',
  'removeLast',
  'removeRange',
  'removeWhere',
  'retainWhere',
};

class BannedMutationWhileIterating extends AnalysisRule {
  BannedMutationWhileIterating()
    : super(
        name: 'type_9',
        description:
            'Adding to or removing from a collection while iterating it '
            'throws ConcurrentModificationError.',
      );

  static const LintCode code = LintCode(
    'type_9',
    'TYPE-9: mutating a collection while iterating it is banned',
    correctionMessage: 'Iterate a copy.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry
      ..addForStatement(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

String? _collectionKey(Expression? expression) {
  if (expression == null) return null;
  final inner = unwrapParentheses(expression);
  if (!isCollectionType(inner.staticType)) return null;
  final simple = inner is SimpleIdentifier;
  if (!simple && inner is! PrefixedIdentifier && inner is! PropertyAccess) {
    return null;
  }
  return inner.toSource().replaceFirst(_thisPrefix, '');
}

typedef _Step = ({Expression source, String name});

_Step? _lazyStep(Expression expression) => switch (expression) {
  MethodInvocation(:final realTarget?, :final methodName)
      when _lazyMethods.contains(methodName.name) =>
    (source: realTarget, name: methodName.name),
  PrefixedIdentifier(:final prefix, :final identifier)
      when _lazyViews.contains(identifier.name) =>
    (source: prefix, name: identifier.name),
  PropertyAccess(:final realTarget, :final propertyName)
      when _lazyViews.contains(propertyName.name) =>
    (source: realTarget, name: propertyName.name),
  _ => null,
};

typedef _Iteration = ({String key, String? view});

_Iteration? _iterationOf(Expression iterable) {
  var current = unwrapParentheses(iterable);
  String? view;
  var keepsElements = true;
  while (true) {
    final key = _collectionKey(current);
    if (key != null) return (key: key, view: keepsElements ? view : null);
    final step = _lazyStep(current);
    if (step == null) return null;
    final isKeyView = step.name == _keysView || step.name == _entriesView;
    if (isKeyView) view = step.name;
    final keeps = isKeyView || _keyKeepingMethods.contains(step.name);
    keepsElements = keepsElements && keeps;
    current = unwrapParentheses(step.source);
  }
}

String? _currentKeyOf(_Iteration iteration, String? loopName) {
  if (loopName == null) return null;
  return switch (iteration.view) {
    _keysView => loopName,
    _entriesView => '$loopName$_entryKey',
    _ => null,
  };
}

class _MutationFinder extends RecursiveAstVisitor<void> {
  _MutationFinder(this.key, this.currentKey);

  final String key;
  final String? currentKey;
  final found = <Expression>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final mutates = _mutators.contains(node.methodName.name);
    if (mutates && _collectionKey(node.realTarget) == key) found.add(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final target = node.leftHandSide;
    if (target is IndexExpression && _addsKey(target)) found.add(node);
    super.visitAssignmentExpression(node);
  }

  bool _addsKey(IndexExpression target) {
    final map = target.realTarget;
    final isMap = map.staticType?.isDartCoreMap ?? false;
    if (currentKey == null || !isMap) return false;
    return _collectionKey(map) == key && target.index.toSource() != currentKey;
  }
}

List<Expression> _mutationsOf(
  _Iteration iteration,
  String? loopName,
  AstNode scope,
) {
  final currentKey = _currentKeyOf(iteration, loopName);
  final finder = _MutationFinder(iteration.key, currentKey);
  scope.accept(finder);
  return finder.found;
}

bool _leavesLoop(Statement? next, AstNode from, ForStatement loop) {
  if (next is ReturnStatement) return true;
  if (next is! BreakStatement || next.label != null) return false;
  return from.thisOrAncestorMatching(_isBreakTarget) == loop;
}

bool _isBreakTarget(AstNode node) =>
    node is ForStatement ||
    node is WhileStatement ||
    node is DoStatement ||
    node is SwitchStatement;

Statement? _statementAfter(Statement statement) {
  final block = statement.parent;
  if (block is! Block) return null;
  final index = block.statements.indexOf(statement) + 1;
  return index < block.statements.length ? block.statements[index] : null;
}

bool _exitsAfter(Expression mutation, ForStatement loop) {
  AstNode? current = mutation;
  while (current != null && current != loop) {
    if (current is FunctionExpression) return false;
    if (current is ReturnStatement) return true;
    final next = current is Statement ? _statementAfter(current) : null;
    if (next != null) return _leavesLoop(next, current, loop);
    current = current.parent;
  }
  return false;
}

String? _loopName(ForEachParts parts) => switch (parts) {
  ForEachPartsWithDeclaration() => parts.loopVariable.name.lexeme,
  ForEachPartsWithIdentifier() => parts.identifier.name,
  _ => null,
};

String? _firstParameterName(ArgumentList arguments) {
  final callback = arguments.arguments.firstOrNull?.argumentExpression;
  if (callback is! FunctionExpression) return null;
  return callback.parameters?.parameters.firstOrNull?.name?.lexeme;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitForStatement(ForStatement node) {
    final parts = node.forLoopParts;
    if (parts is! ForEachParts) return;
    final iteration = _iterationOf(parts.iterable);
    if (iteration == null) return;
    _mutationsOf(iteration, _loopName(parts), node.body)
        .where((mutation) => !_exitsAfter(mutation, node))
        .forEach(rule.reportAtNode);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _forEachName) return;
    final target = node.realTarget;
    final iteration = target == null ? null : _iterationOf(target);
    if (iteration == null) return;
    final isMap = target?.staticType?.isDartCoreMap ?? false;
    final keyed = isMap ? (key: iteration.key, view: _keysView) : iteration;
    final loopName = _firstParameterName(node.argumentList);
    _mutationsOf(keyed, loopName, node.argumentList).forEach(rule.reportAtNode);
  }
}

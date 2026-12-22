import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _forEachName = 'forEach';
const _thisPrefix = 'this.';
const _mapViews = {'keys', 'values', 'entries'};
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

String? _iteratedKey(Expression iterable) {
  final inner = unwrapParentheses(iterable);
  final direct = _collectionKey(inner);
  if (direct != null) return direct;
  if (inner is PrefixedIdentifier &&
      _mapViews.contains(inner.identifier.name)) {
    return _collectionKey(inner.prefix);
  }
  if (inner is PropertyAccess && _mapViews.contains(inner.propertyName.name)) {
    return _collectionKey(inner.realTarget);
  }
  return null;
}

class _MutationFinder extends RecursiveAstVisitor<void> {
  _MutationFinder(this.key);

  final String key;
  final found = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final mutates = _mutators.contains(node.methodName.name);
    if (mutates && _collectionKey(node.realTarget) == key) found.add(node);
    super.visitMethodInvocation(node);
  }
}

List<MethodInvocation> _mutationsOf(String key, AstNode scope) {
  final finder = _MutationFinder(key);
  scope.accept(finder);
  return finder.found;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitForStatement(ForStatement node) {
    final parts = node.forLoopParts;
    if (parts is! ForEachParts) return;
    final key = _iteratedKey(parts.iterable);
    if (key == null) return;
    _mutationsOf(key, node.body).forEach(rule.reportAtNode);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _forEachName) return;
    final target = node.realTarget;
    final key = target == null ? null : _iteratedKey(target);
    if (key == null) return;
    _mutationsOf(key, node.argumentList).forEach(rule.reportAtNode);
  }
}

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _isolateName = 'Isolate';
const _runName = 'run';
const _runInIsolateName = 'runInIsolate';
const _stateName = 'State';

class BannedIsolateCapture extends BannedRule {
  BannedIsolateCapture()
    : super(
        'ASYNC-4',
        banned:
            'an Isolate.run or runInIsolate closure that captures this, ref '
            'or context',
        alternative: 'pass data as arguments',
        description:
            'An isolate closure that captures this, a Ref or a BuildContext '
            'copies the whole object graph or fails at runtime.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isIsolateCall(MethodInvocation node) {
  final name = node.methodName.name;
  if (name == _runInIsolateName) return node.target == null;
  final target = node.target;
  return name == _runName &&
      target is SimpleIdentifier &&
      target.name == _isolateName;
}

bool _isCapturedType(Expression node) {
  final type = node.staticType;
  return isRefType(type) ||
      isBuildContextType(type) ||
      hasSupertypeNamed(type, _stateName);
}

bool _isUnqualified(SimpleIdentifier node) {
  final parent = node.parent;
  return switch (parent) {
    PrefixedIdentifier() => parent.prefix == node,
    PropertyAccess() => parent.propertyName != node,
    MethodInvocation() =>
      parent.methodName != node || parent.realTarget == null,
    _ => true,
  };
}

bool _isImplicitMember(SimpleIdentifier node) {
  final element = node.element;
  if (!isInstanceMember(element)) return false;
  return element?.enclosingElement is InterfaceElement && _isUnqualified(node);
}

bool _isCapturingTearOff(Expression task) => switch (task) {
  SimpleIdentifier(:final element) =>
    element is MethodElement && isInstanceMember(element),
  PropertyAccess(:final realTarget) =>
    realTarget is ThisExpression || _isCapturedType(realTarget),
  PrefixedIdentifier(:final prefix) => _isCapturedType(prefix),
  _ => false,
};

class _CaptureFinder extends RecursiveAstVisitor<void> {
  AstNode? found;

  @override
  void visitThisExpression(ThisExpression node) {
    found ??= node;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_isImplicitMember(node) || _isCapturedType(node)) found ??= node;
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_isIsolateCall(node)) return;
    final arguments = node.argumentList.arguments;
    final task = arguments.isEmpty ? null : arguments.first.argumentExpression;
    if (task is! FunctionExpression) {
      final captures = task != null && _isCapturingTearOff(task);
      if (captures) rule.reportAtNode(task);
      return;
    }
    final finder = _CaptureFinder();
    task.body.accept(finder);
    final captured = finder.found;
    if (captured != null) rule.reportAtNode(captured);
  }
}

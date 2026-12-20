import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import 'type_support.dart';

const _sortName = 'sort';
const _copyingMethods = {'toList', 'sublist'};

class BannedForeignSort extends AnalysisRule {
  BannedForeignSort()
    : super(
        name: 'type_8',
        description:
            'List.sort reorders the list in place, so sorting a list the '
            'function received or stores changes it for every other holder.',
      );

  static const LintCode code = LintCode(
    'type_8',
    'TYPE-8: .sort on a list the function does not own is banned',
    correctionMessage: 'Sort a copy.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _isFreshList(Expression expression) {
  final inner = unwrapParentheses(expression);
  if (inner is ListLiteral) return true;
  if (inner is InstanceCreationExpression) {
    return inner.staticType?.isDartCoreList ?? false;
  }
  if (inner is MethodInvocation) {
    return _copyingMethods.contains(inner.methodName.name);
  }
  return false;
}

bool _isOwnedLocal(Expression target, AstNode context) {
  if (target is! SimpleIdentifier) return false;
  final element = target.element;
  if (element is! LocalVariableElement) return false;
  final body = context.thisOrAncestorOfType<FunctionBody>();
  if (body == null) return false;
  final initializer = declarationIn(body, element)?.initializer;
  return initializer != null && _isFreshList(initializer);
}

bool _isOwned(Expression target, AstNode context) =>
    _isFreshList(target) || _isOwnedLocal(unwrapParentheses(target), context);

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _sortName) return;
    final target = node.realTarget;
    if (target == null || !isListType(target.staticType)) return;
    if (!_isOwned(target, node)) rule.reportAtNode(node.methodName);
  }
}

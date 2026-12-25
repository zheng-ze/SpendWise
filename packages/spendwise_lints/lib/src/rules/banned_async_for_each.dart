import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _forEachName = 'forEach';

class BannedAsyncForEach extends BannedRule {
  BannedAsyncForEach()
    : super(
        'TYPE-12',
        banned: 'forEach with an async closure',
        alternative: 'use a for loop with await',
        description:
            'forEach ignores the Future its callback returns, so an async '
            'callback is neither awaited nor ordered and its errors escape.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

bool _returnsFuture(Argument argument) {
  final type = argument.argumentExpression.staticType;
  return type is FunctionType && type.returnType.isDartAsyncFuture;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _forEachName) return;
    final target = node.realTarget?.staticType;
    final iterates = isIterableType(target) || (target?.isDartCoreMap ?? false);
    final async = node.argumentList.arguments.any(_returnsFuture);
    if (iterates && async) rule.reportAtNode(node.methodName);
  }
}

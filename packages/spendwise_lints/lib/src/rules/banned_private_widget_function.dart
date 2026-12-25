import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _privatePrefix = '_';

class BannedPrivateWidgetFunction extends BannedRule {
  BannedPrivateWidgetFunction()
    : super(
        'WIDG-1',
        banned: 'private function, method or getter returning Widget',
        alternative: 'use a local or its own StatelessWidget',
        description:
            'A private function or method that returns a Widget hides a '
            'widget from the element tree: it cannot be const, keyed or '
            'rebuilt on its own.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addFunctionDeclaration(this, visitor)
      ..addMethodDeclaration(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (node.parent is! CompilationUnit) return;
    _check(node.name, node.returnType?.type);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    _check(node.name, node.returnType?.type);
  }

  void _check(Token name, DartType? returnType) {
    if (!name.lexeme.startsWith(_privatePrefix)) return;
    if (isWidgetType(returnType)) rule.reportAtToken(name);
  }
}

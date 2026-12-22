import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _privatePrefix = '_';

class BannedPrivateWidgetFunction extends AnalysisRule {
  BannedPrivateWidgetFunction()
    : super(
        name: 'widg_1',
        description:
            'A private function or method that returns a Widget hides a '
            'widget from the element tree: it cannot be const, keyed or '
            'rebuilt on its own.',
      );

  static const LintCode code = LintCode(
    'widg_1',
    'WIDG-1: a private function or method returning Widget is banned',
    correctionMessage: 'Use a local or its own StatelessWidget.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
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

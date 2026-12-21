import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _container = 'Container';
const _paintingArguments = ['decoration', 'foregroundDecoration', 'transform'];

class BannedPlainContainer extends AnalysisRule {
  BannedPlainContainer()
    : super(
        name: 'widg_9',
        description:
            'A Container that only sets color, padding, margin, size or '
            'alignment hides which of those it does.',
      );

  static const LintCode code = LintCode(
    'widg_9',
    'WIDG-9: Container without a decoration is banned',
    correctionMessage:
        'Use ColoredBox, Padding, SizedBox, Align or DecoratedBox.',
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

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != _container) return;
    final arguments = node.argumentList;
    final paints = _paintingArguments.any(
      (name) => namedArgumentOf(arguments, name) != null,
    );
    if (paints) return;
    rule.reportAtNode(node.constructorName);
  }
}

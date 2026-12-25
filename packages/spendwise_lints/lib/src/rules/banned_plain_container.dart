import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';

const _container = 'Container';
const _paintingArguments = ['decoration', 'foregroundDecoration', 'transform'];

class BannedPlainContainer extends BannedRule {
  BannedPlainContainer()
    : super(
        'WIDG-9',
        banned: 'Container without a decoration',
        alternative: 'use ColoredBox, Padding, SizedBox, Align or DecoratedBox',
        description:
            'A Container that only sets color, padding, margin, size or '
            'alignment hides which of those it does.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    _Visitor(this).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.className != _container) return;
    final arguments = creation.arguments;
    final paints = _paintingArguments.any(
      (name) => namedArgumentOf(arguments, name) != null,
    );
    if (paints) return;
    rule.reportAtNode(creation.head);
  }
}

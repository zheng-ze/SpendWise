import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedNonFinalLate extends BannedRule {
  BannedNonFinalLate()
    : super(
        'TYPE-3',
        banned: 'non-final late',
        alternative: 'use late final or a constructor argument',
        description:
            'A non-final late variable throws when read before assignment '
            'and can be reassigned after it was read.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addVariableDeclarationList(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitVariableDeclarationList(VariableDeclarationList node) {
    if (node.lateKeyword != null && !node.isFinal) rule.reportAtNode(node);
  }
}

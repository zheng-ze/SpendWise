import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

class BannedCast extends BannedRule {
  BannedCast()
    : super(
        'TYPE-2',
        banned: 'as casts outside the JSON mappers',
        alternative: 'use an is check or a switch on a sealed type',
        plural: true,
        description:
            'An as cast throws at runtime when the value has another type; '
            'an is check or a switch narrows without throwing.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path) && !isMapperFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addAsExpression(this, visitor)
      ..addCastPattern(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitAsExpression(AsExpression node) {
    rule.reportAtNode(node);
  }

  @override
  void visitCastPattern(CastPattern node) {
    rule.reportAtNode(node);
  }
}

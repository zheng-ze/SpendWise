import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

class BannedCast extends AnalysisRule {
  BannedCast()
    : super(
        name: 'type_2',
        description:
            'An as cast throws at runtime when the value has another type; '
            'an is check or a switch narrows without throwing.',
      );

  static const LintCode code = LintCode(
    'type_2',
    'TYPE-2: as casts are banned outside the JSON mappers',
    correctionMessage: 'Use an is check or a switch on a sealed type.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isTypeCheckedFile(path) || isMapperFile(path)) return;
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

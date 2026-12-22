import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

class BannedEnumDefaultCase extends AnalysisRule {
  BannedEnumDefaultCase()
    : super(
        name: 'enum_6',
        description:
            'A default or wildcard case in a switch over an enum or sealed '
            'type hides every case added later from exhaustiveness checking.',
      );

  static const LintCode code = LintCode(
    'enum_6',
    'ENUM-6: default: and _ => are banned in a switch over an enum or '
        'sealed type',
    correctionMessage:
        'List every case so the analyzer checks exhaustiveness '
        '(no_default_cases).',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isCheckedFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry
      ..addSwitchStatement(this, visitor)
      ..addSwitchExpression(this, visitor);
  }
}

bool _isClosedType(Expression expression) =>
    isEnumType(expression.staticType) || isSealedType(expression.staticType);

bool _isCatchAll(GuardedPattern guarded) =>
    guarded.pattern is WildcardPattern && guarded.whenClause == null;

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitSwitchStatement(SwitchStatement node) {
    if (!_isClosedType(node.expression)) return;
    for (final member in node.members) {
      if (member is SwitchDefault) rule.reportAtNode(member);
      if (member is SwitchPatternCase && _isCatchAll(member.guardedPattern)) {
        rule.reportAtNode(member);
      }
    }
  }

  @override
  void visitSwitchExpression(SwitchExpression node) {
    if (!_isClosedType(node.expression)) return;
    for (final switchCase in node.cases) {
      if (_isCatchAll(switchCase.guardedPattern)) rule.reportAtNode(switchCase);
    }
  }
}

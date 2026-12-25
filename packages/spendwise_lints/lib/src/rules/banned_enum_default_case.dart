import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_system.dart';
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
    final visitor = _Visitor(this, context.typeSystem);
    registry
      ..addSwitchStatement(this, visitor)
      ..addSwitchExpression(this, visitor);
  }
}

bool _isClosedType(Expression expression) =>
    isEnumType(expression.staticType) || isSealedType(expression.staticType);

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.typeSystem);

  final AnalysisRule rule;
  final TypeSystem typeSystem;

  @override
  void visitSwitchStatement(SwitchStatement node) {
    final scrutinee = node.expression.staticType;
    if (scrutinee == null || !_isClosedType(node.expression)) return;
    for (final member in node.members) {
      if (member is SwitchDefault) rule.reportAtNode(member);
      if (member is SwitchPatternCase &&
          _isCatchAll(member.guardedPattern, scrutinee)) {
        rule.reportAtNode(member);
      }
    }
  }

  @override
  void visitSwitchExpression(SwitchExpression node) {
    final scrutinee = node.expression.staticType;
    if (scrutinee == null || !_isClosedType(node.expression)) return;
    for (final switchCase in node.cases) {
      if (_isCatchAll(switchCase.guardedPattern, scrutinee)) {
        rule.reportAtNode(switchCase);
      }
    }
  }

  bool _isCatchAll(GuardedPattern guarded, DartType scrutinee) {
    if (guarded.whenClause != null) return false;
    return switch (guarded.pattern) {
      WildcardPattern(:final type) => _covers(type?.type, scrutinee),
      DeclaredVariablePattern(:final type) => _covers(type?.type, scrutinee),
      ObjectPattern(:final type, :final fields) =>
        fields.isEmpty && _covers(type.type, scrutinee),
      _ => false,
    };
  }

  bool _covers(DartType? patternType, DartType scrutinee) =>
      patternType == null ||
      typeSystem.isSubtypeOf(
        typeSystem.promoteToNonNull(scrutinee),
        patternType,
      );
}

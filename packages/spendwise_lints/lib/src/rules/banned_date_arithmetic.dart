import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';

const _timeSeam = 'packages/domain/lib/src/time/';
const _bannedMethods = {'add', 'subtract'};
const _dayCountGetter = 'inDays';
const _differenceMethod = 'difference';
const _hourCountGetter = 'inHours';
const _hoursPerDay = 24;

class BannedDateArithmetic extends BannedRule {
  BannedDateArithmetic()
    : super(
        'DATE-6',
        banned:
            'DateTime.add, DateTime.subtract, difference(...).inDays and '
            'difference(...).inHours ~/ 24',
        alternative:
            'use addDays, subtractDays or daysBetween from '
            'package:domain/domain.dart',
        plural: true,
        description:
            'DateTime.add, DateTime.subtract and difference(...).inDays '
            'shift calendar days by elapsed time, which is wrong across DST.',
      );

  @override
  bool appliesTo(String path) => !path.contains(_timeSeam);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addPropertyAccess(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addBinaryExpression(this, visitor);
  }
}

bool _isDateTime(DartType? type) =>
    type is InterfaceType &&
    type.element.name == 'DateTime' &&
    type.element.library.isDartCore;

bool _isOnDateTime(MethodInvocation node) =>
    _isDateTime(memberReceiverType(node.methodName));

bool _isDateDifference(Expression expression) {
  final source = resolveLocal(expression);
  return source is MethodInvocation &&
      source.methodName.name == _differenceMethod &&
      _isOnDateTime(source);
}

bool _isDifferenceHours(Expression expression) {
  final (target, name) = switch (expression.unParenthesized) {
    PropertyAccess(:final target, :final propertyName) => (
      target,
      propertyName.name,
    ),
    PrefixedIdentifier(:final prefix, :final identifier) => (
      prefix,
      identifier.name,
    ),
    _ => (null, null),
  };
  return name == _hourCountGetter &&
      target != null &&
      _isDateDifference(target);
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_bannedMethods.contains(node.methodName.name)) return;
    if (_isOnDateTime(node)) rule.reportAtNode(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name != _dayCountGetter) return;
    if (_isDateDifference(node.realTarget)) rule.reportAtNode(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name != _dayCountGetter) return;
    if (_isDateDifference(node.prefix)) rule.reportAtNode(node);
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (node.operator.type != TokenType.TILDE_SLASH) return;
    final divisor = node.rightOperand;
    if (divisor is! IntegerLiteral || divisor.value != _hoursPerDay) return;
    if (_isDifferenceHours(node.leftOperand)) rule.reportAtNode(node);
  }
}

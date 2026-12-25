import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _scaledConversion = 'toDecimal';
const _scaleArgument = 'scaleOnInfinitePrecision';
const Set<TokenType> _arithmeticOperators = {
  TokenType.PLUS,
  TokenType.MINUS,
  TokenType.STAR,
  TokenType.SLASH,
};

class BannedUnscaledDecimalDivision extends AnalysisRule {
  BannedUnscaledDecimalDivision()
    : super(
        name: 'money_6',
        description:
            'Decimal division returns an exact Rational, which cannot be '
            'shown or stored until it is given a scale.',
      );

  static const LintCode code = LintCode(
    'money_6',
    'MONEY-6: Decimal division without an explicit scale is banned',
    correctionMessage: 'Use toDecimal(scaleOnInfinitePrecision: ...).',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isCheckedFile(context.definingUnit.file.path)) return;
    registry.addBinaryExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (node.operator.type != TokenType.SLASH) return;
    if (!isMoneyType(node.leftOperand.staticType)) return;
    if (!_isScaled(node) && !_isScaledLocal(node)) rule.reportAtNode(node);
  }

  bool _isScaled(Expression quotient) {
    var current = quotient.parent;
    while (_carriesQuotient(current)) {
      current = current?.parent;
    }
    return current is MethodInvocation &&
        current.methodName.name == _scaledConversion &&
        hasNamedArgument(current, _scaleArgument);
  }

  bool _carriesQuotient(AstNode? node) =>
      node is ParenthesizedExpression ||
      node is BinaryExpression &&
          _arithmeticOperators.contains(node.operator.type);

  bool _isScaledLocal(BinaryExpression division) {
    var initializer = division.parent;
    while (_carriesQuotient(initializer)) {
      initializer = initializer?.parent;
    }
    if (initializer is! VariableDeclaration) return false;
    final element = initializer.declaredFragment?.element;
    if (element is! LocalVariableElement) return false;
    final uses = _UseFinder(element);
    outermostBodyOf(division)?.accept(uses);
    return uses.found.isNotEmpty && uses.found.every(_isScaled);
  }
}

class _UseFinder extends RecursiveAstVisitor<void> {
  _UseFinder(this.element);

  final Element element;
  final found = <SimpleIdentifier>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == element) found.add(node);
  }
}

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _bannedMethod = 'toLowerCase';
const _normalizer = 'normalizedID';
final _idName = RegExp(r'^(id|\w*[a-z0-9]Id|\w*ID)$');

class BannedIdLowercase extends AnalysisRule {
  BannedIdLowercase()
    : super(
        name: 'seam_7',
        description:
            'Lowercasing an ID by hand skips the one place that defines how '
            'IDs are normalized.',
      );

  static const LintCode code = LintCode(
    'seam_7',
    'SEAM-7: toLowerCase on an ID outside normalizedID is banned',
    correctionMessage: 'Use normalizedID.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != _bannedMethod) return;
    final target = node.realTarget;
    if (target == null || !_isIdentifierNamedAsId(target)) return;
    if (!(target.staticType?.isDartCoreString ?? false)) return;
    if (_insideNormalizer(node)) return;
    rule.reportAtNode(node);
  }

  bool _isIdentifierNamedAsId(Expression target) {
    final name = switch (target) {
      SimpleIdentifier() => target.name,
      PrefixedIdentifier() => target.identifier.name,
      PropertyAccess() => target.propertyName.name,
      _ => null,
    };
    return name != null && _idName.hasMatch(name);
  }

  bool _insideNormalizer(AstNode node) {
    final function = node.thisOrAncestorOfType<FunctionDeclaration>();
    return function?.name.lexeme == _normalizer;
  }
}

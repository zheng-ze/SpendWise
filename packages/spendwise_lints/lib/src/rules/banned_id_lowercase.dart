import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';

const _bannedMethod = 'toLowerCase';
const _normalizer = 'normalizedID';
final _idName = RegExp(r'^(id|\w*[a-z0-9]Id|\w*ID)$');

class BannedIdLowercase extends BannedRule {
  BannedIdLowercase()
    : super(
        'SEAM-7',
        banned: 'toLowerCase on an ID outside normalizedID',
        alternative: 'use normalizedID',
        description:
            'Lowercasing an ID by hand skips the one place that defines how '
            'IDs are normalized.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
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
    final name = memberName(target);
    return name != null && _idName.hasMatch(name);
  }

  bool _insideNormalizer(AstNode node) {
    final function = node.thisOrAncestorOfType<FunctionDeclaration>();
    return function?.name.lexeme == _normalizer;
  }
}

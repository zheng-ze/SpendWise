import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

class BannedStoredBuildContext extends BannedRule {
  BannedStoredBuildContext()
    : super(
        'LIFE-5',
        banned: 'a BuildContext stored in a field or captured by a static',
        alternative: 'pass it per call',
        description:
            'A BuildContext kept in a field or a static outlives its element '
            'and is used after the widget unmounts.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addFieldDeclaration(this, visitor)
      ..addTopLevelVariableDeclaration(this, visitor)
      ..addPrimaryConstructorDeclaration(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitFieldDeclaration(FieldDeclaration node) => _check(node.fields);

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) =>
      _check(node.variables);

  @override
  void visitPrimaryConstructorDeclaration(PrimaryConstructorDeclaration node) {
    for (final parameter in node.formalParameters.parameters) {
      final declares =
          parameter.finalKeyword != null || parameter.varKeyword != null;
      final type = parameter.declaredFragment?.element.type;
      final name = parameter.name;
      if (!declares || name == null) continue;
      if (isBuildContextType(type)) rule.reportAtToken(name);
    }
  }

  void _check(VariableDeclarationList list) {
    for (final variable in list.variables) {
      final type = variable.declaredFragment?.element.type;
      if (isBuildContextType(type)) rule.reportAtToken(variable.name);
    }
  }
}

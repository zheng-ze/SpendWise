import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

class BannedStoredBuildContext extends AnalysisRule {
  BannedStoredBuildContext()
    : super(
        name: 'life_5',
        description:
            'A BuildContext kept in a field or a static outlives its element '
            'and is used after the widget unmounts.',
      );

  static const LintCode code = LintCode(
    'life_5',
    'LIFE-5: a BuildContext stored in a field or captured by a static is '
        'banned',
    correctionMessage: 'Pass it per call.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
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

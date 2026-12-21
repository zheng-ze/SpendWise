import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

class BannedLazyIterableField extends AnalysisRule {
  BannedLazyIterableField()
    : super(
        name: 'type_11',
        description:
            'A field typed Iterable can hold a lazy map or where chain that '
            'recomputes on every read and sees later changes to its source.',
      );

  static const LintCode code = LintCode(
    'type_11',
    'TYPE-11: a lazy Iterable stored in a field is banned',
    correctionMessage: 'Store toList() or toSet().',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    registry.addFieldDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    for (final variable in node.fields.variables) {
      final type = variable.declaredFragment?.element.type;
      if (isPlainIterableType(type)) rule.reportAtNode(variable);
    }
  }
}

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

class BannedLazyIterableField extends BannedRule {
  BannedLazyIterableField()
    : super(
        'TYPE-11',
        banned: 'a lazy Iterable stored in a field',
        alternative: 'store toList() or toSet()',
        description:
            'A field typed Iterable can hold a lazy map or where chain that '
            'recomputes on every read and sees later changes to its source.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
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

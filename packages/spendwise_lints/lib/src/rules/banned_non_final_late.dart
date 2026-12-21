import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

class BannedNonFinalLate extends AnalysisRule {
  BannedNonFinalLate()
    : super(
        name: 'type_3',
        description:
            'A non-final late variable throws when read before assignment '
            'and can be reassigned after it was read.',
      );

  static const LintCode code = LintCode(
    'type_3',
    'TYPE-3: non-final late is banned',
    correctionMessage: 'Use late final or a constructor argument.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    registry.addVariableDeclarationList(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitVariableDeclarationList(VariableDeclarationList node) {
    if (node.lateKeyword != null && !node.isFinal) rule.reportAtNode(node);
  }
}

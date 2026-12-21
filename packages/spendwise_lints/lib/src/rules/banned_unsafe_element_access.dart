import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _unsafeGetters = {'first', 'last', 'single'};
const _unsafeMethods = {'reduce', 'elementAt'};

class BannedUnsafeElementAccess extends AnalysisRule {
  BannedUnsafeElementAccess()
    : super(
        name: 'type_5',
        description:
            'first, last, single, reduce and elementAt throw on an empty '
            'or too short iterable.',
      );

  static const LintCode code = LintCode(
    'type_5',
    'TYPE-5: first, last, single, reduce and elementAt are banned on an '
        'iterable',
    correctionMessage: 'Use firstOrNull, lastOrNull, singleOrNull or fold.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    final visitor = _Visitor(this);
    registry.addPrefixedIdentifier(this, visitor);
    registry.addPropertyAccess(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    final unsafe = _unsafeGetters.contains(node.identifier.name);
    if (unsafe && isIterableType(node.prefix.staticType)) {
      rule.reportAtNode(node.identifier);
    }
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    final unsafe = _unsafeGetters.contains(node.propertyName.name);
    if (unsafe && isIterableType(node.realTarget.staticType)) {
      rule.reportAtNode(node.propertyName);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final unsafe = _unsafeMethods.contains(node.methodName.name);
    if (unsafe && isIterableType(node.realTarget?.staticType)) {
      rule.reportAtNode(node.methodName);
    }
  }
}

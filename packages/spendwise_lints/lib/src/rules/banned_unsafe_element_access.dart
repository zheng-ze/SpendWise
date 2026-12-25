import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _unsafeGetters = {'first', 'last', 'single'};
const _unsafeMethods = {'reduce', 'elementAt'};

class BannedUnsafeElementAccess extends BannedRule {
  BannedUnsafeElementAccess()
    : super(
        'TYPE-5',
        banned: 'first, last, single, reduce and elementAt on an iterable',
        alternative: 'use firstOrNull, lastOrNull, singleOrNull or fold',
        plural: true,
        description:
            'first, last, single, reduce and elementAt throw on an empty '
            'or too short iterable.',
      );

  @override
  bool appliesTo(String path) => isTypeCheckedFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry.addSimpleIdentifier(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!_isUnsafe(node)) return;
    if (isIterableType(memberReceiverType(node))) rule.reportAtNode(node);
  }

  bool _isUnsafe(SimpleIdentifier node) {
    final parent = node.parent;
    final isCall = parent is MethodInvocation && parent.methodName == node;
    final names = isCall ? _unsafeMethods : _unsafeGetters;
    return names.contains(node.name);
  }
}

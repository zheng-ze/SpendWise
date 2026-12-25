import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/member_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/receiver_support.dart';
import 'package:spendwise_lints/src/rules/string_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _offsetSeams = ['app/lib/ui/format/text_offsets.dart'];
const _bannedMethods = {'substring', 'codeUnitAt'};
const _bannedProperties = {'length', 'codeUnits', 'runes'};
const Set<String> _bannedMembers = {..._bannedMethods, ..._bannedProperties};
const _splitMethod = 'split';
const _stringName = 'String';

class BannedUtf16StringAccess extends AnalysisRule {
  BannedUtf16StringAccess()
    : super(
        name: 'str_1',
        description:
            'substring, length, codeUnitAt, codeUnits, runes, [] and split("") '
            'count UTF-16 units, so they cut emoji and accented characters '
            'in half.',
      );

  static const LintCode code = LintCode(
    'str_1',
    'STR-1: substring, length, codeUnitAt, codeUnits, runes, [] and '
        'split("") on a String are banned',
    correctionMessage: 'Use characters.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isTypeCheckedFile(path) || pathInAny(path, _offsetSeams)) return;
    final visitor = _Visitor(this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addSimpleIdentifier(this, visitor)
      ..addPatternField(this, visitor)
      ..addIndexExpression(this, visitor);
  }
}

bool _isStringMember(Element? element) {
  final library = element?.library;
  if (library == null || !library.isDartCore) return false;
  return element?.enclosingElement?.name == _stringName;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isEmptySplit(node)) rule.reportAtNode(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!_bannedMembers.contains(node.name)) return;
    if (isStringType(memberReceiverType(node))) {
      rule.reportAtNode(accessOf(node));
    }
  }

  @override
  void visitPatternField(PatternField node) {
    if (!_bannedProperties.contains(node.effectiveName)) return;
    if (_isStringMember(node.element)) rule.reportAtNode(node);
  }

  @override
  void visitIndexExpression(IndexExpression node) {
    final type = receiverTypeOf(node, node.realTarget);
    if (isStringType(type)) rule.reportAtNode(node);
  }

  bool _isEmptySplit(MethodInvocation node) {
    if (node.methodName.name != _splitMethod) return false;
    if (!isStringType(memberReceiverType(node.methodName))) return false;
    final arguments = node.argumentList.arguments;
    if (arguments.isEmpty) return false;
    final first = arguments.first;
    return first is StringLiteral && first.stringValue == '';
  }
}

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/string_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';

const _offsetSeams = ['app/lib/ui/format/text_offsets.dart'];
const _bannedMethods = {'substring', 'codeUnitAt'};
const _bannedProperties = {'length', 'codeUnits', 'runes'};
const Set<String> _bannedMembers = {..._bannedMethods, ..._bannedProperties};
const _splitMethod = 'split';

class BannedUtf16StringAccess extends AnalysisRule {
  BannedUtf16StringAccess()
    : super(
        name: 'str_1',
        description:
            'substring, length, codeUnitAt, codeUnits, runes and split("") '
            'count UTF-16 units, so they cut emoji and accented characters '
            'in half.',
      );

  static const LintCode code = LintCode(
    'str_1',
    'STR-1: substring, length, codeUnitAt, codeUnits, runes and split("") '
        'on a String are banned',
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
    registry.addMethodInvocation(this, visitor);
    registry.addPrefixedIdentifier(this, visitor);
    registry.addPropertyAccess(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!isStringType(node.realTarget?.staticType)) return;
    final name = node.methodName.name;
    if (_bannedMethods.contains(name) || _isEmptySplit(node)) {
      rule.reportAtNode(node);
    }
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (!_bannedMembers.contains(node.identifier.name)) return;
    if (isStringType(node.prefix.staticType)) rule.reportAtNode(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (!_bannedMembers.contains(node.propertyName.name)) return;
    if (isStringType(node.realTarget.staticType)) rule.reportAtNode(node);
  }

  bool _isEmptySplit(MethodInvocation node) {
    if (node.methodName.name != _splitMethod) return false;
    final arguments = node.argumentList.arguments;
    if (arguments.isEmpty) return false;
    final first = arguments.first;
    return first is StringLiteral && first.stringValue == '';
  }
}

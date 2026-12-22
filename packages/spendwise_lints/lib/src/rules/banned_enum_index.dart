import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/enum_support.dart';

const _bannedName = 'index';

class BannedEnumIndex extends AnalysisRule {
  BannedEnumIndex()
    : super(
        name: 'enum_1',
        description:
            'Enum.index changes when a value is reordered, so a stored index '
            'corrupts data.',
      );

  static const LintCode code = LintCode(
    'enum_1',
    'ENUM-1: .index on an enum in persistence mappers, settings and domain is banned',
    correctionMessage: 'Use the explicit code.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isCodedEnumFile(context.definingUnit.file.path)) return;
    final visitor = EnumMemberVisitor(this, _bannedName);
    registry
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

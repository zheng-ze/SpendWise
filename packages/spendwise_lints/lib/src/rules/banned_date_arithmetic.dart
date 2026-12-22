import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

const _timeSeam = 'packages/domain/lib/src/time/';
const _bannedMethods = {'add', 'subtract'};
const _dayCountGetter = 'inDays';
const _differenceMethod = 'difference';

class BannedDateArithmetic extends AnalysisRule {
  BannedDateArithmetic()
    : super(
        name: 'date_6',
        description:
            'DateTime.add, DateTime.subtract and difference(...).inDays '
            'shift calendar days by elapsed time, which is wrong across DST.',
      );

  static const LintCode code = LintCode(
    'date_6',
    'DATE-6: DateTime.add, DateTime.subtract and difference(...).inDays '
        'are banned',
    correctionMessage:
        'Use addDays, subtractDays or daysBetween from '
        'package:domain/domain.dart.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.definingUnit.file.path.contains(_timeSeam)) return;
    final visitor = _Visitor(this);
    registry
      ..addMethodInvocation(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

bool _isDateTime(DartType? type) =>
    type is InterfaceType &&
    type.element.name == 'DateTime' &&
    type.element.library.isDartCore;

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (!_bannedMethods.contains(name)) return;
    if (_isDateTime(node.realTarget?.staticType)) rule.reportAtNode(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name != _dayCountGetter) return;
    final target = node.target;
    if (target is! MethodInvocation) return;
    if (target.methodName.name != _differenceMethod) return;
    if (_isDateTime(target.realTarget?.staticType)) rule.reportAtNode(node);
  }
}

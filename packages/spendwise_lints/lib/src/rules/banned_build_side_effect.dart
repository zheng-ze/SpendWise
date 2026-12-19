import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import 'lifecycle_support.dart';
import 'money_support.dart';
import 'widget_support.dart';

const _setStateName = 'setState';
const _navigatorName = 'Navigator';
const _navigatorStateName = 'NavigatorState';
const _futureName = 'Future';
const _createdTypes = {'Random', 'Future'};
const _listenName = 'listen';
const _navigationPrefixes = ['push', 'pop', 'maybePop', 'replace', 'remove'];
const _presenters = {
  'showDialog',
  'showGeneralDialog',
  'showModalBottomSheet',
  'showBottomSheet',
  'showCupertinoDialog',
  'showCupertinoModalPopup',
  'showMenu',
  'showDatePicker',
  'showTimePicker',
};

class BannedBuildSideEffect extends AnalysisRule {
  BannedBuildSideEffect()
    : super(
        name: 'life_6',
        description:
            'build runs on every rebuild in any order, so a side effect in it '
            'repeats, races or throws.',
      );

  static const LintCode code = LintCode(
    'life_6',
    'LIFE-6: a side effect in build (Random, a future, navigation, a dialog '
        'or setState) is banned',
    correctionMessage: 'Move it out of build.',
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
    registry.addInstanceCreationExpression(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

bool _navigates(MethodInvocation node) {
  final target = node.target;
  final onNavigator =
      (target is SimpleIdentifier && target.name == _navigatorName) ||
      typeName(target?.staticType) == _navigatorStateName;
  if (!onNavigator) return false;
  final name = node.methodName.name;
  return _navigationPrefixes.any(name.startsWith);
}

bool _isSideEffect(MethodInvocation node) {
  final name = node.methodName.name;
  if (name == _listenName) return false;
  if (name == _setStateName && node.target == null) return true;
  if (_presenters.contains(name)) return true;
  if (_navigates(node)) return true;
  return typeName(node.staticType) == _futureName;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!_createdTypes.contains(createdClassName(node))) return;
    if (isBuildPhase(node)) rule.reportAtNode(node.constructorName);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isSideEffect(node) && isBuildPhase(node)) {
      rule.reportAtNode(node.methodName);
    }
  }
}

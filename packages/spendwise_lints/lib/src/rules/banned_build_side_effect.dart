import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _futureName = 'Future';
const _randomName = 'Random';
const _navigationPrefixes = ['push', 'pop', 'maybePop', 'replace', 'remove'];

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
    final visitor = _Visitor(this)..register(registry, this);
    registry.addMethodInvocation(this, visitor);
  }
}

bool _navigates(MethodInvocation node) {
  if (!isNavigatorTarget(node.target)) return false;
  final name = node.methodName.name;
  return _navigationPrefixes.any(name.startsWith);
}

bool _isSideEffect(MethodInvocation node) {
  if (isImplicitSetState(node)) return true;
  if (_navigates(node)) return true;
  return typeName(node.staticType) == _futureName && !_buildsAsync(node);
}

bool _buildsAsync(AstNode node) {
  final method = node.thisOrAncestorOfType<MethodDeclaration>();
  final returned = method?.declaredFragment?.element.returnType;
  if (returned == null) return false;
  return returned.isDartAsyncFuture ||
      returned.isDartAsyncFutureOr ||
      returned.isDartAsyncStream;
}

bool _isEffectCreation(Creation creation) {
  if (creation.className == _randomName) return true;
  return creation.className == _futureName && !_buildsAsync(creation.node);
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (!isBuildPhase(creation.node) || !_isEffectCreation(creation)) return;
    rule.reportAtNode(creation.head);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (isBuildPhase(node) && _isSideEffect(node)) {
      rule.reportAtNode(node.methodName);
    }
  }
}

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _routeSeam = 'app/lib/ui/common/navigation/app_page_route.dart';

const _rawRouteTypes = {
  'MaterialPageRoute',
  'CupertinoPageRoute',
  'PageRouteBuilder',
  'DialogRoute',
  'RawDialogRoute',
  'MaterialPage',
  'CupertinoPage',
};

const Set<String> _rawRouteSupertypes = {..._rawRouteTypes, 'PageRoute'};

const _pushMethods = {
  'push',
  'pushReplacement',
  'pushAndRemoveUntil',
  'replace',
  'replaceRouteBelow',
  'restorablePush',
  'restorablePushReplacement',
  'restorablePushAndRemoveUntil',
  'restorableReplace',
  'restorableReplaceRouteBelow',
};

class BannedRawRoute extends AnalysisRule {
  BannedRawRoute()
    : super(
        name: 'nav_1',
        description:
            'A raw page route or a direct Navigator push bypasses the typed '
            'route classes, so a renamed screen or argument fails at run time.',
      );

  static const LintCode code = LintCode(
    'nav_1',
    'NAV-1: raw page routes and Navigator push calls outside the route seam '
        'are banned',
    correctionMessage:
        'Use a typed route class that extends AppPageRoute, pushed with '
        'pushAppRoute from app/lib/ui/common/navigation/.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path;
    if (!isProductionFile(path) || pathInAny(path, [_routeSeam])) return;
    final visitor = _Visitor(this);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addClassDeclaration(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_rawRouteTypes.contains(createdClassName(node))) {
      rule.reportAtNode(node.constructorName);
    }
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final parent = node.extendsClause?.superclass;
    if (parent == null) return;
    if (_rawRouteSupertypes.contains(parent.element?.name)) {
      rule.reportAtNode(parent);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!_pushMethods.contains(node.methodName.name)) return;
    if (isNavigatorTarget(node.realTarget)) rule.reportAtNode(node.methodName);
  }
}

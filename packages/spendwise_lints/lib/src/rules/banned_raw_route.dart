import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';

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

class BannedRawRoute extends BannedRule {
  BannedRawRoute()
    : super(
        'NAV-1',
        banned:
            'raw page routes and Navigator push calls outside the route seam',
        alternative:
            'use a typed route class that extends AppPageRoute, pushed with '
            'pushAppRoute from app/lib/ui/common/navigation/',
        plural: true,
        description:
            'A raw page route or a direct Navigator push bypasses the typed '
            'route classes, so a renamed screen or argument fails at run time.',
      );

  @override
  bool appliesTo(String path) =>
      isProductionFile(path) && !pathInAny(path, [_routeSeam]);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this)..register(registry, this);
    registry
      ..addClassDeclaration(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (_rawRouteTypes.contains(creation.className)) {
      rule.reportAtNode(creation.head);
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

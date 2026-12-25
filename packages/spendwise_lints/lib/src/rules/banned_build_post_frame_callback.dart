import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/lifecycle_support.dart';

const _callbackName = 'addPostFrameCallback';

class BannedBuildPostFrameCallback extends BannedRule {
  BannedBuildPostFrameCallback()
    : super(
        'LIFE-7',
        banned: 'addPostFrameCallback inside build',
        alternative: 'register it in initState',
        description:
            'A post-frame callback registered in build, or in a helper that '
            'build calls, queues another callback on every rebuild.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final declarations = _Declarations();
    node.accept(declarations);
    final walker = _BuildWalker(declarations.bodies);
    for (final build in declarations.builds) {
      build.accept(walker);
    }
    for (final call in walker.found) {
      rule.reportAtNode(call.methodName);
    }
  }
}

class _Declarations extends RecursiveAstVisitor<void> {
  final bodies = <Element, FunctionBody>{};
  final builds = <FunctionBody>[];

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element != null) bodies[element] = node.body;
    if (node.name.lexeme == buildName) builds.add(node.body);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element != null) bodies[element] = node.functionExpression.body;
    super.visitFunctionDeclaration(node);
  }
}

class _BuildWalker extends RecursiveAstVisitor<void> {
  _BuildWalker(this.bodies);

  final Map<Element, FunctionBody> bodies;
  final found = <MethodInvocation>{};
  final _followed = <Element>{};

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!runsSynchronously(node) && !isBuilderArgument(node)) return;
    super.visitFunctionExpression(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == _callbackName) found.add(node);
    final target = node.realTarget;
    if (target == null || target is ThisExpression) {
      _follow(node.methodName.element);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    final argument = node.argumentExpression;
    if (isBuilderName(node.name.lexeme)) _follow(_tornOff(argument));
    super.visitNamedArgument(node);
  }

  Element? _tornOff(Expression argument) => switch (argument) {
    SimpleIdentifier() => argument.element,
    PrefixedIdentifier() => argument.identifier.element,
    PropertyAccess() => argument.propertyName.element,
    _ => null,
  };

  void _follow(Element? called) {
    final element = called?.baseElement;
    if (element == null || !_followed.add(element)) return;
    bodies[element]?.accept(this);
  }
}

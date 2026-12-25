import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/path_support.dart';
import 'package:spendwise_lints/src/rules/riverpod_support.dart';

const _isAutoDisposeName = 'isAutoDispose';

class BannedNonAutoDisposeProvider extends BannedRule {
  BannedNonAutoDisposeProvider()
    : super(
        'RIVER-9',
        banned: 'a non-autoDispose provider in app/lib/ui',
        alternative: 'use autoDispose',
        description:
            'A provider that never disposes keeps its state and listeners '
            'alive after the last screen using it is gone.',
      );

  @override
  bool appliesTo(String path) => isUiProductionFile(path);

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addTopLevelVariableDeclaration(this, _Visitor(this));
  }
}

bool _keepsAlive(VariableDeclaration variable) {
  final initializer = variable.initializer;
  if (initializer == null) return false;
  final chain = providerChain(initializer);
  if (chain == null) return false;
  if (chain.contains(autoDisposeName)) return false;
  return !_setsAutoDispose(initializer);
}

bool _setsAutoDispose(Expression initializer) {
  final arguments = switch (initializer) {
    MethodInvocation() => initializer.argumentList,
    FunctionExpressionInvocation() => initializer.argumentList,
    _ => creationOf(initializer)?.arguments,
  };
  if (arguments == null) return false;
  final flag = namedArgumentOf(arguments, _isAutoDisposeName);
  return flag is BooleanLiteral && flag.value;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) {
    for (final variable in node.variables.variables) {
      if (_keepsAlive(variable)) rule.reportAtToken(variable.name);
    }
  }
}

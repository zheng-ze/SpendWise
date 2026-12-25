import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/drift_support.dart';
import 'package:spendwise_lints/src/rules/type_support.dart';
import 'package:spendwise_lints/src/rules/write_count_support.dart';

const _maxWrites = 1;

class BannedUnbatchedWrites extends AnalysisRule {
  BannedUnbatchedWrites()
    : super(
        name: 'data_4',
        description:
            'Two writes outside a transaction can leave the ledger half '
            'written when the second one fails.',
      );

  static const LintCode code = LintCode(
    'data_4',
    'DATA-4: more than one write outside a transaction is banned',
    correctionMessage: 'Wrap in transaction.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isTypeCheckedFile(context.definingUnit.file.path)) return;
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

class _Declarations extends RecursiveAstVisitor<void> {
  final bodies = <Element, FunctionBody>{};

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    final element = node.declaredFragment?.element.baseElement;
    if (element != null) bodies[element] = node.functionExpression.body;
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment?.element.baseElement;
    if (element != null) bodies[element] = node.body;
    super.visitMethodDeclaration(node);
  }
}

bool _containsWrite(FunctionBody body, WriteHelpers helpers) {
  final finder = WriteFinder(helpers, shallow: false);
  body.accept(finder);
  return finder.found != null;
}

WriteHelpers _writeHelpers(Map<Element, FunctionBody> bodies) {
  final helpers = <Element>{};
  var grew = true;
  while (grew) {
    final before = helpers.length;
    for (final entry in bodies.entries) {
      if (helpers.contains(entry.key)) continue;
      if (_containsWrite(entry.value, helpers)) helpers.add(entry.key);
    }
    grew = helpers.length > before;
  }
  return helpers;
}

bool _isTransactionCallback(FunctionExpression node) {
  final arguments = node.parent;
  final call = arguments is ArgumentList ? arguments.parent : null;
  return call is MethodInvocation && isDriftTransaction(call);
}

bool _isCountedByCaller(FunctionExpression node) {
  final call = node.thisOrAncestorOfType<ArgumentList>()?.parent;
  if (call == null || !repeatedArguments(call).contains(node)) return false;
  return node.thisOrAncestorOfType<FunctionBody>() != null;
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final declarations = _Declarations();
    node.accept(declarations);
    final helpers = _writeHelpers(declarations.bodies);
    final checker = _Checker(rule, helpers);
    node.accept(checker);
  }
}

class _Checker extends RecursiveAstVisitor<void> {
  _Checker(this.rule, this.helpers) : counter = WriteCounter(helpers);

  final AnalysisRule rule;
  final WriteHelpers helpers;
  final WriteCounter counter;

  void _check(FunctionBody body) {
    if (counter.count(body) <= _maxWrites) return;
    final first = WriteFinder(helpers, shallow: true);
    body.accept(first);
    final write = first.found;
    if (write != null) rule.reportAtNode(write);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    _check(node.body);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    _check(node.body);
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _check(node.functionExpression.body);
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    final named = node.parent is FunctionDeclaration;
    final covered = _isTransactionCallback(node) || _isCountedByCaller(node);
    if (!named && !covered) _check(node.body);
    super.visitFunctionExpression(node);
  }
}

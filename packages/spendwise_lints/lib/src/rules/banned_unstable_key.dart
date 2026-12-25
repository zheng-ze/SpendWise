import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';

const _freshKeys = {'UniqueKey', 'GlobalKey'};
const _valueKeys = {'ValueKey', 'Key', 'ObjectKey', 'PageStorageKey'};
const _buildName = 'build';
const _indexed = 'indexed';
const _builderArguments = {'itemBuilder', 'separatorBuilder'};
const _firstIndexCallbacks = {'generate', 'mapIndexed'};
const _builderIndexPosition = 1;
const _sliverDelegate = 'SliverChildBuilderDelegate';
const _recordIndex = r'$1';
const _entryIndex = 'key';
const _mapView = 'asMap';
const _entries = 'entries';

class BannedUnstableKey extends AnalysisRule {
  BannedUnstableKey()
    : super(
        name: 'widg_7',
        description:
            'A key created in build or taken from a list position changes '
            'identity on rebuild or reorder, so the element loses its state.',
      );

  static const LintCode code = LintCode(
    'widg_7',
    'WIDG-7: UniqueKey() or GlobalKey() created in build, and an index-based '
        'key, are banned',
    correctionMessage: 'Use a stable ValueKey of the item id.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    _Visitor(this).register(registry, this);
  }
}

bool _insideBuild(AstNode node) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) return parent.name.lexeme == _buildName;
    if (parent is FunctionDeclaration) return false;
  }
  return false;
}

String? _callbackIndexName(FunctionExpression function) {
  final parent = function.parent;
  final parameters = function.parameters?.parameters;
  if (parameters == null) return null;
  if (_isIndexBuilder(parent)) {
    return parameters.elementAtOrNull(_builderIndexPosition)?.name?.lexeme;
  }
  final call = parent is ArgumentList ? parent.parent : null;
  if (!_firstIndexCallbacks.contains(_calledName(call))) return null;
  return parameters.firstOrNull?.name?.lexeme;
}

bool _isIndexBuilder(AstNode? parent) => switch (parent) {
  NamedArgument() => _builderArguments.contains(parent.name.lexeme),
  ArgumentList(parent: final call) =>
    creationOf(call)?.className == _sliverDelegate,
  _ => false,
};

String? _calledName(AstNode? call) => switch (call) {
  MethodInvocation() => call.methodName.name,
  _ => creationOf(call)?.name,
};

String? _indexMember(Expression iterable) => switch (iterable) {
  PrefixedIdentifier(identifier: SimpleIdentifier(name: _indexed)) ||
  PropertyAccess(
    propertyName: SimpleIdentifier(name: _indexed),
  ) => _recordIndex,
  PropertyAccess(
    propertyName: SimpleIdentifier(name: _entries),
    target: MethodInvocation(methodName: SimpleIdentifier(name: _mapView)),
  ) =>
    _entryIndex,
  _ => null,
};

ForLoopParts? _loopParts(AstNode node) => switch (node) {
  ForElement() => node.forLoopParts,
  ForStatement() => node.forLoopParts,
  _ => null,
};

Iterable<String> _counterNames(ForPartsWithDeclarations loop) sync* {
  for (final variable in loop.variables.variables) {
    if (variable.initializer?.staticType?.isDartCoreInt ?? false) {
      yield variable.name.lexeme;
    }
  }
}

Iterable<String> _indexedNames(ForEachPartsWithPattern loop) sync* {
  if (_indexMember(loop.iterable) != _recordIndex) return;
  final pattern = loop.pattern;
  if (pattern is! RecordPattern || pattern.fields.isEmpty) return;
  final first = pattern.fields.first.pattern;
  if (first is DeclaredVariablePattern) yield first.name.lexeme;
}

(String, String)? _loopEntry(AstNode node) {
  final loop = _loopParts(node);
  if (loop is! ForEachPartsWithDeclaration) return null;
  final member = _indexMember(loop.iterable);
  if (member == null) return null;
  return (loop.loopVariable.name.lexeme, member);
}

(String, String)? _callbackEntry(FunctionExpression function) {
  final arguments = function.parent;
  final call = arguments?.parent;
  if (arguments is! ArgumentList || call is! MethodInvocation) return null;
  final target = call.realTarget;
  if (target == null) return null;
  final member = _indexMember(target);
  final parameter = function.parameters?.parameters.firstOrNull?.name?.lexeme;
  if (member == null || parameter == null) return null;
  return (parameter, member);
}

Iterable<String> _loopNames(AstNode node) => switch (_loopParts(node)) {
  final ForPartsWithDeclarations loop => _counterNames(loop),
  final ForEachPartsWithPattern loop => _indexedNames(loop),
  _ => const [],
};

final class _Positions {
  final Set<String> names = {};
  final Set<(String, String)> members = {};

  bool get isEmpty => names.isEmpty && members.isEmpty;

  void addFrom(AstNode node) {
    names.addAll(_loopNames(node));
    final entry = _loopEntry(node);
    if (entry != null) members.add(entry);
    if (node is! FunctionExpression) return;
    final name = _callbackIndexName(node);
    if (name != null) names.add(name);
    final member = _callbackEntry(node);
    if (member != null) members.add(member);
  }
}

_Positions _positionsAround(AstNode node) {
  final positions = _Positions();
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent is FunctionDeclaration || parent is MethodDeclaration) break;
    positions.addFrom(parent);
  }
  return positions;
}

class _IndexUse extends RecursiveAstVisitor<void> {
  _IndexUse(this.positions);

  final _Positions positions;
  bool found = false;

  @override
  void visitIndexExpression(IndexExpression node) => node.target?.accept(this);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _checkMember(node.prefix, node.identifier);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _checkMember(node.target, node.propertyName);
    super.visitPropertyAccess(node);
  }

  void _checkMember(Expression? target, SimpleIdentifier property) {
    if (target is! SimpleIdentifier) return;
    final member = (target.name, property.name);
    if (positions.members.contains(member)) found = true;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (positions.names.contains(node.name) &&
        (node.staticType?.isDartCoreInt ?? false)) {
      found = true;
    }
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    final name = creation.className;
    if (_freshKeys.contains(name) && _insideBuild(creation.node)) {
      rule.reportAtNode(creation.head);
    }
    if (_valueKeys.contains(name) && _usesIndex(creation)) {
      rule.reportAtNode(creation.head);
    }
  }

  bool _usesIndex(Creation creation) {
    final positions = _positionsAround(creation.node);
    if (positions.isEmpty) return false;
    final use = _IndexUse(positions);
    creation.arguments.accept(use);
    return use.found;
  }
}

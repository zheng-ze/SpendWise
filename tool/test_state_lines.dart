import 'package:analyzer/dart/ast/ast.dart';

import 'test_ast.dart';

const _setUpCallee = 'setUp';
const _tearDownCallees = {'tearDown', 'addTearDown'};
const _viewOwners = ['tester.view', 'tester.platformDispatcher'];
final _globalOverride = RegExp(
  r'^(debugDefaultTargetPlatformOverride|debugNetworkImageHttpClientProvider)$'
  r'|^tester\.(view|platformDispatcher)\.\w+(TestValue)?$',
);
const _overrideCalls = {'setMockMethodCallHandler', 'setSurfaceSize'};

List<int> sharedStateLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    ..._unreset(source, source.unit, _topLevelLists(source)),
    for (final block in _scopeBlocks(source))
      ..._unreset(source, block, _localLists(block)),
  ]);
}

List<VariableDeclarationList> _topLevelLists(ParsedSource source) => [
  for (final declaration in source.unit.declarations)
    if (declaration is TopLevelVariableDeclaration)
      if (_isShared(declaration.variables)) declaration.variables,
];

List<VariableDeclarationList> _localLists(Block block) => [
  for (final statement in block.statements)
    if (statement is VariableDeclarationStatement)
      if (_isShared(statement.variables)) statement.variables,
];

bool _isShared(VariableDeclarationList list) {
  if (list.isConst) return false;
  return !list.isFinal || list.isLate || list.variables.any(_startsEmpty);
}

bool _startsEmpty(VariableDeclaration variable) =>
    switch (variable.initializer) {
      ListLiteral(:final elements, constKeyword: null) => elements.isEmpty,
      SetOrMapLiteral(:final elements, constKeyword: null) => elements.isEmpty,
      _ => false,
    };

List<VariableDeclaration> _unreset(
  ParsedSource source,
  AstNode scope,
  List<VariableDeclarationList> lists,
) {
  if (lists.isEmpty) return const [];
  final reset = _assignedInSetUp(source, scope);
  return [
    for (final list in lists)
      for (final variable in list.variables)
        if (!reset.contains(variable.name.lexeme)) variable,
  ];
}

Iterable<Block> _scopeBlocks(ParsedSource source) {
  final mains = [
    for (final function in source.unit.declarations)
      if (function is FunctionDeclaration && function.name.lexeme == 'main')
        function.functionExpression,
  ];
  final groups = [
    for (final call in source.calls)
      if (call.callee == 'group')
        ...call.positional.whereType<FunctionExpression>(),
  ];
  return [...mains, ...groups]
      .map((function) => function.body)
      .whereType<BlockFunctionBody>()
      .map((body) => body.block);
}

Set<String> _assignedInSetUp(ParsedSource source, AstNode scope) {
  final setUps = [
    for (final node in nodesWithin(scope))
      if (callOf(node) case final call? when call.callee == _setUpCallee)
        if (!_isInNestedGroup(node, scope)) call.argumentList,
  ];
  final helpers = _helperBodies(source, setUps);
  return {
    for (final root in [...setUps, ...helpers])
      for (final node in nodesWithin(root)) ?_resetName(node),
  };
}

bool _isInNestedGroup(AstNode node, AstNode scope) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent == scope) return false;
    if (parent is MethodInvocation && parent.methodName.name == 'group') {
      return true;
    }
  }
  return false;
}

String? _resetName(AstNode node) {
  if (node is AssignmentExpression) return node.leftHandSide.toSource();
  if (node is PrefixedIdentifier && node.identifier.name == 'clear') {
    return node.prefix.name;
  }
  if (node is! MethodInvocation || node.methodName.name != 'clear') return null;
  return node.realTarget?.toSource();
}

List<FunctionBody> _helperBodies(ParsedSource source, List<AstNode> roots) {
  final functions = {
    for (final function in source.all<FunctionDeclaration>())
      function.name.lexeme: function.functionExpression.body,
  };
  final found = <String, FunctionBody>{};
  final pending = [...roots];
  while (pending.isNotEmpty) {
    for (final name in _namesIn(pending.removeLast())) {
      final body = functions[name];
      if (body == null || found.containsKey(name)) continue;
      found[name] = body;
      pending.add(body);
    }
  }
  return [...found.values];
}

Iterable<String> _namesIn(AstNode root) sync* {
  for (final node in nodesWithin(root)) {
    if (node is SimpleIdentifier) yield node.name;
  }
}

List<int> leakedOverrideLines(List<String> lines) {
  final source = ParsedSource(lines);
  final overrides = <(AstNode, String)>[
    for (final node in source.all<AssignmentExpression>())
      if (_globalOverride.hasMatch(node.leftHandSide.toSource()))
        if (node.rightHandSide is! NullLiteral)
          (node, node.leftHandSide.toSource()),
    for (final call in source.calls)
      if (_overrideCalls.contains(call.method))
        if (!_clears(call)) (call.node, _targetOf(call)),
  ];
  if (overrides.isEmpty) return const [];
  final resets = [..._teardowns(source), ..._finallyBlocks(source)];
  return source.linesOf([
    for (final (node, target) in overrides)
      if (!resets.any((reset) => _restores(reset, node, target))) node,
  ]);
}

bool _clears(Call call) => call.positional.lastOrNull is NullLiteral;

String _targetOf(Call call) {
  if (call.method != 'setMockMethodCallHandler') return call.method;
  return call.positional.firstOrNull?.toSource() ?? call.method;
}

List<(AstNode, AstNode)> _teardowns(ParsedSource source) => [
  for (final call in source.calls)
    if (_tearDownCallees.contains(call.method))
      (_scopeOf(call.node), call.argumentList),
];

List<(AstNode, AstNode)> _finallyBlocks(ParsedSource source) => [
  for (final statement in source.all<TryStatement>())
    if (statement.finallyBlock case final block?) (statement, block),
];

AstNode _scopeOf(AstNode node) {
  final function = node.thisOrAncestorOfType<FunctionExpression>();
  if (function == null) return node.root;
  final owner = function.parent?.parent;
  final inSetUp =
      owner is MethodInvocation && owner.methodName.name == _setUpCallee;
  return inSetUp ? _scopeOf(owner) : function;
}

bool _restores((AstNode, AstNode) reset, AstNode node, String target) {
  final (scope, body) = reset;
  if (node.thisOrAncestorMatching((ancestor) => ancestor == scope) == null) {
    return false;
  }
  return nodesWithin(body).any((step) => _isReset(step, target));
}

bool _isReset(AstNode step, String target) {
  if (step is AssignmentExpression) {
    return step.leftHandSide.toSource() == target;
  }
  if (step is MethodInvocation) return _resetsByCall(step, target);
  if (step is! PrefixedIdentifier && step is! PropertyAccess) return false;
  return _viewResets(target).contains(step.toSource());
}

bool _resetsByCall(MethodInvocation step, String target) {
  final call = callOf(step)!;
  if (_viewResets(target).contains(call.callee)) return true;
  if (!_overrideCalls.contains(call.method) || !_clears(call)) return false;
  return _targetOf(call) == target;
}

Set<String> _viewResets(String target) {
  final owner = _viewOwners.where(target.startsWith).firstOrNull;
  if (owner == null) return const {};
  final property = target.substring(owner.length + 1);
  final name = '${property[0].toUpperCase()}${property.substring(1)}';
  final resets = owner.endsWith('view')
      ? ['reset', 'reset$name']
      : ['clearAllTestValues', 'clear$name'];
  return {for (final reset in resets) '$owner.$reset'};
}

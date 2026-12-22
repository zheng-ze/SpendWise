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
      if (_isMutable(declaration.variables)) declaration.variables,
];

List<VariableDeclarationList> _localLists(Block block) => [
  for (final statement in block.statements)
    if (statement is VariableDeclarationStatement)
      if (_isMutable(statement.variables) || statement.variables.isLate)
        statement.variables,
];

bool _isMutable(VariableDeclarationList list) => !list.isConst && !list.isFinal;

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
        call.argumentList,
  ];
  final helpers = _helperBodies(source, setUps);
  return {
    for (final root in [...setUps, ...helpers])
      for (final node in nodesWithin(root))
        if (node is AssignmentExpression) node.leftHandSide.toSource(),
  };
}

List<FunctionBody> _helperBodies(ParsedSource source, List<AstNode> roots) {
  final called = {
    for (final root in roots)
      for (final node in nodesWithin(root))
        if (callOf(node) case final call?) call.callee,
  };
  return [
    for (final function in source.all<FunctionDeclaration>())
      if (called.contains(function.name.lexeme))
        function.functionExpression.body,
  ];
}

List<int> leakedOverrideLines(List<String> lines) {
  final source = ParsedSource(lines);
  final overrides = <(AstNode, String)>[
    for (final node in source.all<AssignmentExpression>())
      if (_globalOverride.hasMatch(node.leftHandSide.toSource()))
        (node, node.leftHandSide.toSource()),
    for (final call in source.calls)
      if (_overrideCalls.contains(call.method)) (call.node, _targetOf(call)),
  ];
  if (overrides.isEmpty) return const [];
  final teardowns = [
    for (final call in source.calls)
      if (_tearDownCallees.contains(call.method)) call.argumentList.toSource(),
  ];
  return source.linesOf([
    for (final (node, target) in overrides)
      if (!_isReset(target, teardowns)) node,
  ]);
}

String _targetOf(Call call) {
  if (call.method != 'setMockMethodCallHandler') return call.method;
  return call.positional.firstOrNull?.toSource() ?? call.method;
}

bool _isReset(String target, List<String> teardowns) {
  final owner = _viewOwners.where(target.startsWith).firstOrNull;
  final restoring = owner == null ? target : '$owner.reset';
  return teardowns.any((teardown) => teardown.contains(restoring));
}

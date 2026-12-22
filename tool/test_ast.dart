import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

const _newline = '\n';
final _typeArguments = RegExp('<[^()]*>');

class Call {
  const Call(this.node, this.callee, this.argumentList);

  final Expression node;
  final String callee;
  final ArgumentList argumentList;

  String get method => callee.split('.').last;

  List<Expression> get positional => [
    for (final argument in argumentList.arguments)
      if (argument is! NamedArgument) argument.argumentExpression,
  ];

  Expression? named(String name) {
    for (final argument in argumentList.arguments.whereType<NamedArgument>()) {
      if (argument.name.lexeme == name) return argument.argumentExpression;
    }
    return null;
  }
}

class ParsedSource {
  factory ParsedSource(List<String> lines) {
    final text = lines.join(_newline);
    if (text == _lastText) return _last;
    final result = parseString(content: text, throwIfDiagnostics: false);
    final unit = result.unit;
    _lastText = text;
    return _last = ParsedSource._(result.lineInfo, unit, nodesWithin(unit));
  }
  ParsedSource._(this._lines, this.unit, this.nodes);

  static String? _lastText;
  static late ParsedSource _last;

  final LineInfo _lines;
  final CompilationUnit unit;
  final List<AstNode> nodes;

  Iterable<T> all<T>() => nodes.whereType<T>();

  late final List<Call> calls = [for (final node in nodes) ?callOf(node)];

  int lineAt(int offset) => _lines.getLocation(offset).lineNumber;

  List<int> linesOf(Iterable<AstNode> found) =>
      {for (final node in found) lineAt(node.offset)}.toList()..sort();
}

List<int> callLines(List<String> lines, bool Function(Call) matches) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final call in source.calls)
      if (matches(call)) call.node,
  ]);
}

String _calleeName(String source) => source.replaceAll(_typeArguments, '');

Call? callOf(AstNode node) => switch (node) {
  MethodInvocation() => Call(node, _invocationName(node), node.argumentList),
  InstanceCreationExpression() => Call(
    node,
    _calleeName(node.constructorName.toSource()),
    node.argumentList,
  ),
  _ => null,
};

String _invocationName(MethodInvocation node) {
  final target = node.realTarget;
  final name = node.methodName.name;
  if (target == null) return name;
  return '${_calleeName(target.toSource())}.$name';
}

List<AstNode> nodesWithin(AstNode root) {
  final collector = _NodeCollector();
  root.accept(collector);
  return collector.nodes;
}

class _NodeCollector extends GeneralizingAstVisitor<void> {
  final List<AstNode> nodes = [];

  @override
  void visitNode(AstNode node) {
    nodes.add(node);
    super.visitNode(node);
  }
}

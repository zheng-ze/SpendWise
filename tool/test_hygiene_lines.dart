import 'package:analyzer/dart/ast/ast.dart';

import 'comment_lines.dart';
import 'test_ast.dart';
import 'test_bodies.dart';

const _suppressingArguments = {'skip', 'solo', 'retry'};
const _suppressingAnnotations = {'Skip', 'Retry'};
const _suppressingCalls = {'fail', 'markTestSkipped'};
const Set<String> _groupCallees = {...testCallees, 'group'};
const _waitCalls = {'Future.delayed', 'sleep'};
const _timeoutType = 'Timeout';
const _fileSystemTypes = {
  'File',
  'Directory',
  'Link',
  'HttpClient',
  'FileImage',
  'NetworkImage',
};
const _ioCalls = {
  'HttpServer.bind',
  'ServerSocket.bind',
  'Socket.connect',
  'SecureSocket.connect',
  'WebSocket.connect',
  'Image.file',
  'Image.network',
};
final _networkImport = RegExp('^package:(http|dio|web_socket_channel)/');
final _mockingImport = RegExp('^package:mockito/');
const _goldenNames = {'matchesGoldenFile', 'goldenFileComparator'};

List<int> suppressedTestLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final annotation in source.all<Annotation>())
      if (_suppressingAnnotations.contains(annotation.name.name)) annotation,
    for (final call in source.calls)
      if (_suppresses(call)) call.node,
  ]);
}

bool _suppresses(Call call) {
  if (_suppressingCalls.contains(call.callee)) return true;
  if (!_groupCallees.contains(call.callee)) return false;
  return _suppressingArguments.any((name) => call.named(name) != null);
}

List<int> realWaitLines(List<String> lines) => callLines(
  lines,
  (call) => _waitCalls.contains(call.callee) || _pumpsLiteral(call),
);

bool _pumpsLiteral(Call call) {
  if (call.method != 'pump') return false;
  if (call.positional.isEmpty) return false;
  return callOf(call.positional.first)?.callee == 'Duration';
}

List<int> unseededRandomLines(List<String> lines) => callLines(
  lines,
  (call) => call.callee == 'Random' && call.argumentList.arguments.isEmpty,
);

List<int> noisyTestLines(List<String> lines) {
  final source = ParsedSource(lines);
  final printed = source.linesOf([
    for (final call in source.calls)
      if (call.callee == 'print' || call.callee == 'debugPrint') call.node,
  ]);
  final suppressed = commentLineNumbers(
    lines,
  ).where((number) => ignoreCommentPattern.hasMatch(lines[number - 1]));
  return {...printed, ...suppressed}.toList()..sort();
}

List<int> untimedWidgetTestLines(List<String> lines) => callLines(
  lines,
  (call) => call.callee == 'testWidgets' && !_hasNamedTimeout(call),
);

bool _hasNamedTimeout(Call call) {
  final timeout = call.named('timeout');
  if (timeout == null) return false;
  final wrapper = callOf(timeout);
  if (wrapper == null) return _isName(timeout);
  if (wrapper.callee != _timeoutType) return false;
  return wrapper.positional.every(_isName);
}

bool _isName(Expression expression) =>
    expression is Identifier || expression is PropertyAccess;

List<int> externalIoLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final directive in source.all<ImportDirective>())
      if (_imports(directive, _networkImport)) directive,
    for (final call in source.calls)
      if (_touchesIo(call)) call.node,
  ]);
}

bool _touchesIo(Call call) =>
    _ioCalls.contains(call.callee) ||
    call.callee.split('.').take(2).any(_fileSystemTypes.contains);

bool _imports(ImportDirective directive, RegExp pattern) =>
    pattern.hasMatch(directive.uri.stringValue ?? '');

List<int> mockAndGoldenLines(List<String> lines) {
  final source = ParsedSource(lines);
  return source.linesOf([
    for (final directive in source.all<ImportDirective>())
      if (_imports(directive, _mockingImport)) directive,
    for (final identifier in source.all<SimpleIdentifier>())
      if (_goldenNames.contains(identifier.name)) identifier,
  ]);
}

List<int> stopwatchLines(List<String> lines) =>
    callLines(lines, (call) => call.callee == 'Stopwatch');

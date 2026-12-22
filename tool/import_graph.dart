import 'dart:io';
import 'dart:math' show min;

import 'package:yaml/yaml.dart';

import 'findings.dart';
import 'pubspec_rules.dart';
import 'repo_packages.dart';

class GraphRule extends RepoRule {
  const GraphRule({
    required super.id,
    required super.group,
    required super.banned,
    required super.alternative,
  });
}

const cycleRule = GraphRule(
  id: 'BOUND-8',
  group: boundariesGroup,
  banned: 'a circular import',
  alternative: 'extract the shared type',
);
const unusedDependencyRule = GraphRule(
  id: 'BOUND-21',
  group: boundariesGroup,
  banned: 'a declared dependency that no file imports',
  alternative: 'remove it from the pubspec.yaml',
);
const List<GraphRule> graphRules = [cycleRule, unusedDependencyRule];

const _dartExtension = '.dart';
const _packagePrefix = 'package:';
const _dartPrefix = 'dart:';
const _optionsFile = 'analysis_options.yaml';
const _newline = '\n';
const _includeKey = 'include';
const _commandLineOnlyDependencies = {'build_runner', 'drift_dev', 'coverage'};
final _directive = RegExp(
  r"^[ \t]*(?:import|export)\s+'([^']+)'((?:\s+if\s*\([^)]*\)\s*'[^']+')*)",
  multiLine: true,
);
final _configuredUri = RegExp(r"if\s*\([^)]*\)\s*'([^']+)'");
final _packageReference = RegExp('package:([a-z0-9_]+)/');

class _Edge {
  const _Edge(this.target, this.line);

  final String target;
  final int line;
}

Iterable<String> _dartFilesUnder(String root) =>
    walkFiles(Directory(root)).where((path) => path.endsWith(_dartExtension));

String _normalize(String path) {
  final parts = <String>[];
  for (final part in path.split('/')) {
    if (part == '..' && parts.isNotEmpty) {
      parts.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      parts.add(part);
    }
  }
  return parts.join('/');
}

String? _resolve(String uri, String from, Map<String, RepoPackage> byName) {
  if (uri.startsWith(_dartPrefix)) return null;
  if (!uri.startsWith(_packagePrefix)) {
    return _normalize('${from.substring(0, from.lastIndexOf('/'))}/$uri');
  }
  final rest = uri.substring(_packagePrefix.length);
  final package = byName[rest.substring(0, rest.indexOf('/'))];
  if (package == null) return null;
  final inside = rest.substring(rest.indexOf('/') + 1);
  return _normalize('${package.libPath}/$inside');
}

List<({int line, String uri})> _directiveUris(String text) {
  final found = <({int line, String uri})>[];
  var line = 1;
  var scanned = 0;
  for (final match in _directive.allMatches(text)) {
    line += _newline.allMatches(text.substring(scanned, match.start)).length;
    scanned = match.start;
    final uris = [
      match.group(1)!,
      for (final configured in _configuredUri.allMatches(match.group(2)!))
        configured.group(1)!,
    ];
    found.addAll([for (final uri in uris) (line: line, uri: uri)]);
  }
  return found;
}

List<_Edge> _edgesOf(
  String path,
  String text,
  Map<String, RepoPackage> byName,
) {
  final edges = <_Edge>[];
  for (final directive in _directiveUris(text)) {
    final target = _resolve(directive.uri, path, byName);
    if (target != null) edges.add(_Edge(target, directive.line));
  }
  return edges;
}

Map<String, List<_Edge>> _importGraph(List<RepoPackage> packages) {
  final byName = {for (final package in packages) package.name: package};
  final graph = <String, List<_Edge>>{};
  for (final package in packages) {
    for (final file in _dartFilesUnder(package.libPath)) {
      final path = _normalize(file);
      graph[path] = _edgesOf(path, File(file).readAsStringSync(), byName);
    }
  }
  for (final edges in graph.values) {
    edges.removeWhere((edge) => !graph.containsKey(edge.target));
  }
  return graph;
}

class _Tarjan {
  _Tarjan(this._graph);

  final Map<String, List<_Edge>> _graph;
  final Map<String, int> _index = {};
  final Map<String, int> _low = {};
  final List<String> _stack = [];
  final Set<String> _onStack = {};
  final List<Set<String>> components = [];

  void run() {
    for (final node in _graph.keys) {
      if (!_index.containsKey(node)) _visit(node);
    }
  }

  void _visit(String node) {
    _index[node] = _low[node] = _index.length;
    _stack.add(node);
    _onStack.add(node);
    for (final edge in _graph[node]!) {
      _follow(node, edge.target);
    }
    if (_low[node] == _index[node]) _close(node);
  }

  void _follow(String node, String target) {
    if (!_index.containsKey(target)) {
      _visit(target);
      _low[node] = min(_low[node]!, _low[target]!);
    } else if (_onStack.contains(target)) {
      _low[node] = min(_low[node]!, _index[target]!);
    }
  }

  void _close(String root) {
    final members = <String>{};
    String member;
    do {
      member = _stack.removeLast();
      _onStack.remove(member);
      members.add(member);
    } while (member != root);
    final selfLoop = _graph[root]!.any((edge) => edge.target == root);
    if (members.length > 1 || selfLoop) components.add(members);
  }
}

List<Finding> cycleFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
}) {
  final graph = _importGraph(packages);
  final tarjan = _Tarjan(graph)..run();
  final findings = <Finding>[];
  for (final members in tarjan.components) {
    if (selected != null && !members.any(selected.contains)) continue;
    for (final member in members.toList()..sort()) {
      final edge = graph[member]!.firstWhere(
        (edge) => members.contains(edge.target),
      );
      findings.add(cycleRule.at(member, edge.line));
    }
  }
  return findings;
}

Set<String> _importedPackages(String file) => {
  for (final directive in _directiveUris(File(file).readAsStringSync()))
    if (directive.uri.startsWith(_packagePrefix))
      _packageReference.firstMatch(directive.uri)!.group(1)!,
};

Set<String> _referencedPackages(RepoPackage package) {
  return {
    for (final file in _dartFilesUnder(package.path))
      ..._importedPackages(file),
    ..._optionsPackages('${package.path}/$_optionsFile', {}),
  };
}

Iterable<String> _relativeIncludes(String options) {
  final root = loadYaml(options);
  final include = root is YamlMap ? root[_includeKey] : null;
  final includes = include is YamlList ? include : [include];
  return includes.whereType<String>().where(
    (uri) => !uri.startsWith(_packagePrefix),
  );
}

Set<String> _optionsPackages(String path, Set<String> visited) {
  final options = File(path);
  if (!visited.add(path) || !options.existsSync()) return const {};
  final text = options.readAsStringSync();
  final folder = path.substring(0, path.lastIndexOf('/') + 1);
  return {
    for (final match in _packageReference.allMatches(text)) match.group(1)!,
    for (final include in _relativeIncludes(text))
      ..._optionsPackages(_normalize('$folder$include'), visited),
  };
}

bool _isTouched(RepoPackage package, Set<String>? selected) =>
    selected == null ||
    selected.any((path) => path.startsWith('${package.path}/'));

List<Finding> unusedDependencyFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
}) {
  final findings = <Finding>[];
  for (final package in packages.where((p) => _isTouched(p, selected))) {
    final referenced = _referencedPackages(package);
    final entries = parsePubspec(File(package.pubspecPath).readAsStringSync());
    for (final entry in entries) {
      if (entry.section == overridesSection) continue;
      if (_commandLineOnlyDependencies.contains(entry.name)) continue;
      if (referenced.contains(entry.name)) continue;
      findings.add(unusedDependencyRule.at(package.pubspecPath, entry.line));
    }
  }
  return findings;
}

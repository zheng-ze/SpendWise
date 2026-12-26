import 'dart:math' show min;

import 'package:yaml/yaml.dart';

import 'dart_imports.dart';
import 'findings.dart';
import 'pubspec_rules.dart';
import 'repo_files.dart';
import 'repo_packages.dart';
import 'source_roots.dart';

const cycleRule = RepoRule(
  id: 'BOUND-8',
  group: boundariesGroup,
  banned: 'a circular import',
  alternative: 'extract the shared type',
);
const unusedDependencyRule = RepoRule(
  id: 'BOUND-21',
  group: boundariesGroup,
  banned: 'a declared dependency that no file imports',
  alternative: 'remove it from the pubspec.yaml',
);
const uiReachRule = RepoRule(
  id: 'BOUND-23',
  group: boundariesGroup,
  banned:
      'an app/lib/ui import chain that reaches Drift, persistence/, import/ or ledger/',
  alternative:
      'depend on an interface provider in app/lib/boot/ and bind it in app_bindings.dart',
);
const List<RepoRule> graphRules = [
  cycleRule,
  unusedDependencyRule,
  uiReachRule,
];

const _optionsFile = 'analysis_options.yaml';
const _includeKey = 'include';
const _driftPrefix = 'package:drift/';
const _chainArrow = ' -> ';
const _commandLineOnlyDependencies = {'build_runner', 'drift_dev', 'coverage'};
final _packageReference = RegExp('package:([a-z0-9_]+)/');

class _Edge {
  const _Edge(this.target, this.line);

  final String target;
  final int line;
}

List<_Edge> _edgesOf(
  String path,
  String text,
  Map<String, RepoPackage> byName,
) {
  final edges = <_Edge>[];
  for (final directive in importUris(text)) {
    final target = resolveUri(directive.uri, path, byName);
    if (target != null) edges.add(_Edge(target, directive.line));
  }
  return edges;
}

Map<String, List<_Edge>> _importGraph(
  List<RepoPackage> packages,
  RepoFiles files,
) {
  final byName = {for (final package in packages) package.name: package};
  final graph = <String, List<_Edge>>{};
  for (final package in packages) {
    for (final file in dartFilesUnder(files, package.libPath)) {
      final path = normalizePath(file);
      graph[path] = _edgesOf(path, files.read(file) ?? '', byName);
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
  required RepoFiles files,
}) {
  final graph = _importGraph(packages, files);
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

void _addDriftEdges(Map<String, List<_Edge>> graph, RepoFiles files) {
  for (final path in graph.keys.toList()) {
    for (final directive in importUris(files.read(path) ?? '')) {
      if (!directive.uri.startsWith(_driftPrefix)) continue;
      graph[path]!.add(_Edge(directive.uri, directive.line));
    }
  }
}

bool _isUi(String path) => uiRoots.any(path.startsWith);

bool _isUnreachable(String node) =>
    node.startsWith(_driftPrefix) || uiUnreachableRoots.any(node.startsWith);

Map<String, List<String>> _shortestChains(
  Map<String, List<_Edge>> graph,
  String start,
) {
  final chains = {
    start: [start],
  };
  final pending = [start];
  for (var i = 0; i < pending.length; i++) {
    final node = pending[i];
    if (_isUnreachable(node)) continue;
    final targets = [for (final edge in graph[node] ?? <_Edge>[]) edge.target]
      ..sort();
    for (final target in targets) {
      if (_isUi(target) || chains.containsKey(target)) continue;
      chains[target] = [...chains[node]!, target];
      pending.add(target);
    }
  }
  return chains;
}

List<String>? _firstOffending(Map<String, List<String>> chains) {
  for (final MapEntry(key: node, value: chain) in chains.entries) {
    if (_isUnreachable(node)) return chain;
  }
  return null;
}

int _byLengthThenText(List<String> a, List<String> b) {
  final length = a.length.compareTo(b.length);
  if (length != 0) return length;
  return a.join(_chainArrow).compareTo(b.join(_chainArrow));
}

class _UiReach {
  _UiReach(this._graph, this._selected);

  final Map<String, List<_Edge>> _graph;
  final Set<String>? _selected;
  final Map<String, List<String>?> _tails = {};

  List<String>? chainFrom(String start) {
    final chains = _shortestChains(_graph, start);
    final shortest = _firstOffending(chains);
    final selected = _selected;
    if (shortest == null || selected == null) return shortest;
    if (shortest.any(selected.contains)) return shortest;
    final through = [
      for (final middle in selected)
        if (chains[middle] case final head?)
          if (_tailFrom(middle) case final tail?) [...head, ...tail.skip(1)],
    ]..sort(_byLengthThenText);
    return through.firstOrNull;
  }

  List<String>? _tailFrom(String node) => _tails.putIfAbsent(
    node,
    () => _firstOffending(_shortestChains(_graph, node)),
  );
}

List<Finding> uiReachFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
  required RepoFiles files,
}) {
  final graph = _importGraph(packages, files);
  _addDriftEdges(graph, files);
  final reach = _UiReach(graph, selected);
  final findings = <Finding>[];
  for (final path in graph.keys.where(_isUi).toList()..sort()) {
    final chain = reach.chainFrom(path);
    if (chain == null) continue;
    final edge = graph[path]!.firstWhere((edge) => edge.target == chain[1]);
    final detail = chain.join(_chainArrow);
    findings.add(uiReachRule.at(path, edge.line, detail: detail));
  }
  return findings;
}

Set<String> _importedPackages(String text) => {
  for (final directive in importUris(text))
    if (directive.uri.startsWith(packagePrefix))
      _packageReference.firstMatch(directive.uri)!.group(1)!,
};

Set<String> _referencedPackages(RepoPackage package, RepoFiles files) {
  return {
    for (final file in dartFilesUnder(files, package.path))
      ..._importedPackages(files.read(file) ?? ''),
    ..._optionsPackages('${package.path}/$_optionsFile', files, {}),
  };
}

Iterable<String> _relativeIncludes(String options) {
  final root = loadYaml(options);
  final include = root is YamlMap ? root[_includeKey] : null;
  final includes = include is YamlList ? include : [include];
  return includes.whereType<String>().where(
    (uri) => !uri.startsWith(packagePrefix),
  );
}

Set<String> _optionsPackages(
  String path,
  RepoFiles files,
  Set<String> visited,
) {
  final text = visited.add(path) ? files.read(path) : null;
  if (text == null) return const {};
  final folder = path.substring(0, path.lastIndexOf('/') + 1);
  return {
    for (final match in _packageReference.allMatches(text)) match.group(1)!,
    for (final include in _relativeIncludes(text))
      ..._optionsPackages(normalizePath('$folder$include'), files, visited),
  };
}

bool _isTouched(RepoPackage package, Set<String>? selected) =>
    selected == null ||
    selected.any((path) => path.startsWith('${package.path}/'));

List<Finding> unusedDependencyFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
  required RepoFiles files,
}) {
  final findings = <Finding>[];
  for (final package in packages.where((p) => _isTouched(p, selected))) {
    final referenced = _referencedPackages(package, files);
    final entries = parsePubspec(files.read(package.pubspecPath) ?? '');
    for (final entry in entries) {
      if (entry.section == overridesSection) continue;
      if (_commandLineOnlyDependencies.contains(entry.name)) continue;
      if (referenced.contains(entry.name)) continue;
      findings.add(unusedDependencyRule.at(package.pubspecPath, entry.line));
    }
  }
  return findings;
}

import 'dart:math' show min;

import 'package:yaml/yaml.dart';

import 'dart_imports.dart';
import 'findings.dart';
import 'import_chains.dart';
import 'pubspec_rules.dart';
import 'repo_files.dart';
import 'repo_packages.dart';
import 'source_roots.dart';
import 'ui_layers.dart';

export 'import_chains.dart' show ImportEdge, ImportGraph;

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
  uiLayerRule,
  uiTestLayerRule,
];

const _optionsFile = 'analysis_options.yaml';
const _includeKey = 'include';
const _driftPrefix = 'package:drift/';
const _libOnly = ['lib'];
const _commandLineOnlyDependencies = {'build_runner', 'drift_dev', 'coverage'};
final _packageReference = RegExp('package:([a-z0-9_]+)/');

String? _targetOf(String uri, String path, Map<String, RepoPackage> byName) =>
    uri.startsWith(_driftPrefix) ? uri : resolveUri(uri, path, byName);

List<ImportEdge> _edgesOf(
  String path,
  String text,
  Map<String, RepoPackage> byName,
) {
  final edges = <ImportEdge>[];
  for (final directive in importUris(text)) {
    final target = _targetOf(directive.uri, path, byName);
    if (target != null) edges.add(ImportEdge(target, directive.line));
  }
  return edges;
}

void _addDriftLeaves(ImportGraph graph) {
  final leaves = {
    for (final edges in graph.values)
      for (final edge in edges)
        if (edge.target.startsWith(_driftPrefix)) edge.target,
  };
  for (final leaf in leaves) {
    graph[leaf] = [];
  }
}

Iterable<String> _filesIn(
  RepoPackage package,
  RepoFiles files,
  List<String> directories,
) => [
  for (final directory in directories)
    ...dartFilesUnder(files, '${package.path}/$directory'),
];

ImportGraph importGraph(
  List<RepoPackage> packages,
  RepoFiles files, {
  List<String> directories = _libOnly,
}) {
  final byName = {for (final package in packages) package.name: package};
  final graph = <String, List<ImportEdge>>{};
  for (final package in packages) {
    for (final file in _filesIn(package, files, directories)) {
      final path = normalizePath(file);
      graph[path] = _edgesOf(path, files.read(file) ?? '', byName);
    }
  }
  _addDriftLeaves(graph);
  for (final edges in graph.values) {
    edges.removeWhere((edge) => !graph.containsKey(edge.target));
  }
  return graph;
}

class _Tarjan {
  _Tarjan(this._graph);

  final ImportGraph _graph;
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

List<Finding> cycleFindings(
  ImportGraph graph, {
  required Set<String>? selected,
}) {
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

bool _isUi(String path) => uiRoots.any(path.startsWith);

bool _isUnreachable(String node) =>
    node.startsWith(_driftPrefix) || uiUnreachableRoots.any(node.startsWith);

List<Finding> uiReachFindings(
  ImportGraph graph, {
  required Set<String>? selected,
}) {
  final reach = ImportReach(
    graph,
    selected,
    stopsAt: _isUnreachable,
    skips: _isUi,
  );
  final findings = <Finding>[];
  for (final path in graph.keys.where(_isUi).toList()..sort()) {
    final chain = reach.chainTo(path, _isUnreachable);
    if (chain == null) continue;
    final edge = graph[path]!.firstWhere((edge) => edge.target == chain[1]);
    final detail = chain.join(chainArrow);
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

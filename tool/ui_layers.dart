import 'findings.dart';
import 'import_chains.dart';
import 'source_roots.dart';

const uiLayerRule = RepoRule(
  id: 'BOUND-24',
  group: boundariesGroup,
  banned: 'an app/lib/ui import of a higher UI layer or of another feature',
  alternative: 'move the shared code down a layer or take a required callback',
);
const uiTestLayerRule = RepoRule(
  id: 'BOUND-25',
  group: boundariesGroup,
  banned: 'an app/test/ui file that reaches a UI layer its folder may not use',
  alternative: 'host the feature alone or move the test to the matching folder',
);

const _shellUnit = 'shell';
const _moneyUnit = 'money';
const _commonUnit = 'common';
const _baseUnits = {'format', 'theme', 'strings', 'symbol_map.dart'};
const _shellRank = 4;
const _moneyRank = 3;
const _featureRank = 2;
const _commonRank = 1;
const _baseRank = 0;
const _fileStartLine = 1;

int _rank(String unit) {
  if (_baseUnits.contains(unit)) return _baseRank;
  return switch (unit) {
    _shellUnit => _shellRank,
    _moneyUnit => _moneyRank,
    _commonUnit => _commonRank,
    _ => _featureRank,
  };
}

bool _mayImport(String from, String to) {
  if (from == to) return true;
  final rank = _rank(from);
  if (rank == _baseRank) return _rank(to) == _baseRank;
  return _rank(to) < rank;
}

bool _isUi(String path) => path.startsWith(uiRoot);

String _uiUnit(String path) => path.substring(uiRoot.length).split('/').first;

List<String> _sortedUnder(ImportGraph graph, String root) =>
    graph.keys.where((path) => path.startsWith(root)).toList()..sort();

Finding _chainFinding(RepoRule rule, ImportGraph graph, List<String> chain) {
  final source = chain.first;
  final edge = graph[source]!.firstWhere((edge) => edge.target == chain[1]);
  return rule.at(source, edge.line, detail: chain.join(chainArrow));
}

List<Finding> uiLayerFindings(
  ImportGraph graph, {
  required Set<String>? selected,
}) {
  final reach = ImportReach(graph, selected, stopsAt: _isUi);
  return [
    for (final source in _sortedUnder(graph, uiRoot))
      for (final chain in _offendingImports(reach, source))
        _chainFinding(uiLayerRule, graph, chain),
  ];
}

List<List<String>> _offendingImports(ImportReach reach, String source) {
  final unit = _uiUnit(source);
  bool offends(String node) => _isUi(node) && !_mayImport(unit, _uiUnit(node));
  final targets = reach.chainsFrom(source).keys.where(offends).toList()..sort();
  return [
    for (final target in targets)
      ?reach.chainTo(source, (node) => node == target),
  ];
}

List<Finding> uiTestLayerFindings(
  ImportGraph graph, {
  required Set<String>? selected,
}) {
  final reach = ImportReach(graph, selected, stopsAt: _isUi);
  return [
    for (final source in _sortedUnder(graph, uiTestRoot))
      ?_testFinding(graph, reach, source, selected),
  ];
}

Finding? _testFinding(
  ImportGraph graph,
  ImportReach reach,
  String source,
  Set<String>? selected,
) {
  final relative = source.substring(uiTestRoot.length);
  final slash = relative.indexOf('/');
  if (slash < 0) {
    if (selected != null && !selected.contains(source)) return null;
    return uiTestLayerRule.at(source, _fileStartLine, detail: source);
  }
  final unit = relative.substring(0, slash);
  bool offends(String node) => _isUi(node) && !_mayImport(unit, _uiUnit(node));
  final chain = reach.chainTo(source, offends);
  if (chain == null) return null;
  return _chainFinding(uiTestLayerRule, graph, chain);
}

import 'findings.dart';

class ImportEdge {
  const ImportEdge(this.target, this.line);

  final String target;
  final int line;
}

typedef ImportGraph = Map<String, List<ImportEdge>>;

typedef NodeTest = bool Function(String node);

const chainArrow = ' -> ';

Finding chainFinding(RepoRule rule, ImportGraph graph, List<String> chain) {
  final source = chain.first;
  final edge = graph[source]!.firstWhere((edge) => edge.target == chain[1]);
  return rule.at(source, edge.line, detail: chain.join(chainArrow));
}

bool _never(String node) => false;

int _byLengthThenText(List<String> a, List<String> b) {
  final length = a.length.compareTo(b.length);
  if (length != 0) return length;
  return a.join(chainArrow).compareTo(b.join(chainArrow));
}

List<String>? _firstMatch(Map<String, List<String>> chains, NodeTest offends) {
  for (final MapEntry(key: node, value: chain) in chains.entries) {
    if (offends(node)) return chain;
  }
  return null;
}

class ImportReach {
  ImportReach(
    this._graph,
    this._selected, {
    required this.stopsAt,
    this.skips = _never,
  });

  final ImportGraph _graph;
  final Set<String>? _selected;
  final NodeTest stopsAt;
  final NodeTest skips;
  final Map<String, Map<String, List<String>>> _chains = {};

  Map<String, List<String>> chainsFrom(String start) =>
      _chains.putIfAbsent(start, () => _search(start));

  List<String>? chainTo(String start, NodeTest offends) {
    final chains = chainsFrom(start);
    final shortest = _firstMatch(chains, offends);
    final selected = _selected;
    if (shortest == null || selected == null) return shortest;
    if (shortest.any(selected.contains)) return shortest;
    final through = [
      for (final middle in selected)
        if (chains[middle] case final head?)
          if (_tail(middle, offends) case final tail?)
            [...head, ...tail.skip(1)],
    ]..sort(_byLengthThenText);
    return through.firstOrNull;
  }

  List<String>? _tail(String middle, NodeTest offends) {
    if (offends(middle)) return [middle];
    if (stopsAt(middle)) return null;
    return _firstMatch(chainsFrom(middle), offends);
  }

  Map<String, List<String>> _search(String start) {
    final chains = {
      start: [start],
    };
    final pending = [start];
    for (var i = 0; i < pending.length; i++) {
      final node = pending[i];
      if (node != start && stopsAt(node)) continue;
      for (final target in _targetsOf(node)) {
        if (skips(target) || chains.containsKey(target)) continue;
        chains[target] = [...chains[node]!, target];
        pending.add(target);
      }
    }
    return chains;
  }

  List<String> _targetsOf(String node) =>
      [for (final edge in _graph[node] ?? <ImportEdge>[]) edge.target]..sort();
}

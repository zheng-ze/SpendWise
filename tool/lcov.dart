const _sourcePrefix = 'SF:';
const _linePrefix = 'DA:';
const _branchPrefix = 'BRDA:';
const _fieldSeparator = ',';
const _neverEvaluated = '-';
const _libraryMarker = 'lib/';

typedef CoverageRecord = ({int line, int hits});

typedef _BranchID = ({int line, int block, int branch});

final class SourceCoverage {
  final Map<int, int> _lineHits = {};
  final Map<_BranchID, int> _branchHits = {};

  List<CoverageRecord> get lines => [
    for (final MapEntry(:key, :value) in _lineHits.entries)
      (line: key, hits: value),
  ];

  List<CoverageRecord> get branches => [
    for (final MapEntry(:key, :value) in _branchHits.entries)
      (line: key.line, hits: value),
  ];
}

String _libraryPath(String path) {
  final marker = path.lastIndexOf('/$_libraryMarker');
  if (marker >= 0) return path.substring(marker + 1);
  return path;
}

void _keepHighest<K>(Map<K, int> hitsByKey, K key, int hits) {
  final previous = hitsByKey[key] ?? 0;
  hitsByKey[key] = hits > previous ? hits : previous;
}

List<String> _fields(String record, String prefix) =>
    record.substring(prefix.length).split(_fieldSeparator);

void _addLine(SourceCoverage source, String record) {
  final fields = _fields(record, _linePrefix);
  _keepHighest(source._lineHits, int.parse(fields[0]), int.parse(fields[1]));
}

void _addBranch(SourceCoverage source, String record) {
  final [line, block, branch, hits] = _fields(record, _branchPrefix);
  final id = (
    line: int.parse(line),
    block: int.parse(block),
    branch: int.parse(branch),
  );
  final count = hits == _neverEvaluated ? 0 : int.parse(hits);
  _keepHighest(source._branchHits, id, count);
}

Map<String, SourceCoverage> parseLcov(Iterable<String> report) {
  final sources = <String, SourceCoverage>{};
  late SourceCoverage current;
  for (final record in report) {
    if (record.startsWith(_sourcePrefix)) {
      final path = _libraryPath(record.substring(_sourcePrefix.length));
      current = sources.putIfAbsent(path, SourceCoverage.new);
      continue;
    }
    if (record.startsWith(_linePrefix)) _addLine(current, record);
    if (record.startsWith(_branchPrefix)) _addBranch(current, record);
  }
  return sources;
}

// Requires a minimum line coverage on every edited source file of one package, so legacy files are
// not touched until someone edits them.
//
// Run from the repository root:
//   dart run tool/coverage_changed.dart --package app --lcov app/coverage/lcov.info --min 80 --base origin/main
import 'dart:io';

import 'coverage_exclusions.dart';

const _sourcePrefix = 'SF:';
const _lineRecordPrefix = 'DA:';
const _recordSeparator = ',';
const _libraryMarker = 'lib/';
const _percentScale = 100;
const _percentDigits = 1;
const _nonStatementPrefixes = ['//', 'import ', 'export ', 'part ', 'library'];

Map<String, String> _parseArguments(List<String> arguments) {
  final values = <String, String>{};
  for (var i = 0; i + 1 < arguments.length; i += 2) {
    values[arguments[i].replaceFirst('--', '')] = arguments[i + 1];
  }
  return values;
}

String _libraryPath(String path) {
  final marker = path.lastIndexOf('/$_libraryMarker');
  if (marker >= 0) return path.substring(marker + 1);
  return path;
}

Map<String, Map<int, int>> _readHits(File report) {
  final hitsBySource = <String, Map<int, int>>{};
  late Map<int, int> current;
  for (final line in report.readAsLinesSync()) {
    if (line.startsWith(_sourcePrefix)) {
      final path = _libraryPath(line.substring(_sourcePrefix.length));
      current = hitsBySource.putIfAbsent(path, () => {});
      continue;
    }
    if (!line.startsWith(_lineRecordPrefix)) continue;
    final parts = line
        .substring(_lineRecordPrefix.length)
        .split(_recordSeparator);
    final number = int.parse(parts[0]);
    final hits = int.parse(parts[1]);
    final previous = current[number] ?? 0;
    current[number] = hits > previous ? hits : previous;
  }
  return hitsBySource;
}

List<String> _changedLibraryFiles(String package, String base) {
  final diff = Process.runSync('git', [
    'diff',
    '--name-only',
    '--diff-filter=ACMR',
    '$base...HEAD',
  ]);
  if (diff.exitCode != 0) {
    stderr.writeln('git diff failed: ${diff.stderr}');
    exit(2);
  }
  final prefix = '$package/';
  return (diff.stdout as String)
      .split('\n')
      .where((path) => path.startsWith('$prefix$_libraryMarker'))
      .where((path) => path.endsWith('.dart'))
      .map((path) => path.substring(prefix.length))
      .where((path) => !isCoverageExcluded(path))
      .toList();
}

bool _hasStatements(File source) {
  for (final raw in source.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (_nonStatementPrefixes.any(line.startsWith)) continue;
    return true;
  }
  return false;
}

void main(List<String> arguments) {
  final options = _parseArguments(arguments);
  final package = options['package']!;
  final minimum = double.parse(options['min']!);
  final hitsBySource = _readHits(File(options['lcov']!));
  final changed = _changedLibraryFiles(package, options['base']!);

  final failures = <String>[];
  for (final path in changed) {
    if (!_hasStatements(File('$package/$path'))) continue;
    final hits = hitsBySource[path];
    if (hits == null || hits.isEmpty) {
      failures.add(
        '$package/$path: no coverage data (no test loads this file)',
      );
      continue;
    }
    final hit = hits.values.where((count) => count > 0).length;
    final percent = hit * _percentScale / hits.length;
    if (percent >= minimum) continue;
    final shown = percent.toStringAsFixed(_percentDigits);
    failures.add('$package/$path: $shown% line coverage, needs $minimum%');
  }

  if (failures.isEmpty) {
    stdout.writeln(
      'coverage_changed: ${changed.length} edited files in $package meet $minimum%',
    );
    return;
  }
  failures.forEach(stderr.writeln);
  stderr.writeln('coverage_changed: add tests for the files you edited.');
  exitCode = 1;
}

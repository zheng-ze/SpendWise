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

final _lineComment = RegExp(r'//.*');
final _blockComment = RegExp(r'/\*[\s\S]*?\*/');
final _functionBody = RegExp(r'\)\s*(async\*?|sync\*)?\s*(\{|=>)');
final _arrowBody = RegExp(r'=>');
final _fieldInitializer = RegExp(r'\b(final|var|late)\b[^;(]*=');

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

/// Whether a file contains code the VM can execute. Enums, typedefs, abstract contracts and
/// constant constructors have no coverable lines, so a missing coverage record is expected for them.
bool _hasExecutableCode(File source) {
  final text = source
      .readAsStringSync()
      .replaceAll(_blockComment, '')
      .replaceAll(_lineComment, '');
  return _functionBody.hasMatch(text) ||
      _arrowBody.hasMatch(text) ||
      _fieldInitializer.hasMatch(text);
}

void main(List<String> arguments) {
  final options = _parseArguments(arguments);
  final package = options['package']!;
  final minimum = double.parse(options['min']!);
  final hitsBySource = _readHits(File(options['lcov']!));
  final changed = _changedLibraryFiles(package, options['base']!);

  final failures = <String>[];
  for (final path in changed) {
    final hits = hitsBySource[path];
    final loaded = hits != null && hits.isNotEmpty;
    if (!loaded && !_hasExecutableCode(File('$package/$path'))) continue;
    if (!loaded) {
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

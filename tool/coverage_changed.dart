import 'dart:io';

import 'coverage_exclusions.dart';
import 'git_changed.dart';
import 'lcov.dart';

const _libraryMarker = 'lib/';
const _percentScale = 100;
const _percentDigits = 1;
const _minimumLineOption = 'min';
const _minimumBranchOption = 'min-branch';

Map<String, String> _parseArguments(List<String> arguments) {
  final values = <String, String>{};
  for (var i = 0; i + 1 < arguments.length; i += 2) {
    values[arguments[i].replaceFirst('--', '')] = arguments[i + 1];
  }
  return values;
}

List<String> _changedLibraryFiles(String package, String base) {
  final prefix = '$package/';
  return filesChangedSince(base)
      .where((path) => path.startsWith('$prefix$_libraryMarker'))
      .where((path) => path.endsWith('.dart'))
      .map((path) => path.substring(prefix.length))
      .where((path) => !isCoverageExcluded(path))
      .toList();
}

String? _shortfall(
  String file,
  String kind,
  List<CoverageRecord> records,
  double minimum,
) {
  if (records.isEmpty) return null;
  final missed = records.where((record) => record.hits == 0).toList();
  final hit = records.length - missed.length;
  final percent = hit * _percentScale / records.length;
  if (percent >= minimum) return null;
  final lines = {for (final record in missed) record.line}.toList()..sort();
  final shown = percent.toStringAsFixed(_percentDigits);
  return '$file: $shown% $kind coverage, needs $minimum%; '
      'uncovered at lines ${lines.join(', ')}';
}

List<String> _fileFailures(
  String file,
  SourceCoverage coverage,
  double minimumLine,
  double? minimumBranch,
) => [
  ?_shortfall(file, 'line', coverage.lines, minimumLine),
  if (minimumBranch != null)
    ?_shortfall(file, 'branch', coverage.branches, minimumBranch),
];

void main(List<String> arguments) {
  final options = _parseArguments(arguments);
  final package = options['package']!;
  final minimum = double.parse(options[_minimumLineOption]!);
  final branchOption = options[_minimumBranchOption];
  final minimumBranch = branchOption == null
      ? null
      : double.parse(branchOption);
  final lcovPath = options['lcov']!;
  final report = parseLcov(File(lcovPath).readAsLinesSync());
  final List<String> changed;
  try {
    changed = _changedLibraryFiles(package, options['base']!);
  } on GitFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = gitFailureExitCode;
    return;
  }

  if (changed.isNotEmpty &&
      minimumBranch != null &&
      report.values.every((source) => source.branches.isEmpty)) {
    stderr.writeln(
      'coverage_changed: $lcovPath has no BRDA record, so branch coverage '
      'cannot be checked. Collect it with --branch-coverage.',
    );
    exitCode = 1;
    return;
  }

  final failures = <String>[];
  for (final path in changed) {
    final coverage = report[path];
    if (coverage != null && coverage.lines.isNotEmpty) {
      final file = '$package/$path';
      failures.addAll(_fileFailures(file, coverage, minimum, minimumBranch));
      continue;
    }
    if (!hasExecutableCode(File('$package/$path').readAsStringSync())) continue;
    failures.add('$package/$path: no coverage data (no test loads this file)');
  }

  if (failures.isEmpty) {
    final branches = minimumBranch == null
        ? ''
        : ' and $minimumBranch% branches';
    stdout.writeln(
      'coverage_changed: ${changed.length} edited files in $package meet '
      '$minimum%$branches',
    );
    return;
  }
  failures.forEach(stderr.writeln);
  stderr.writeln('coverage_changed: add tests for the files you edited.');
  exitCode = 1;
}

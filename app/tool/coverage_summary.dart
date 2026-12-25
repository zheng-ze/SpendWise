import 'dart:io';

import '../../tool/coverage_exclusions.dart';
import '../../tool/lcov.dart';

const _percentScale = 100;
const _percentDigits = 2;

String _percent(int hit, int found) {
  if (found == 0) return '0';
  return (hit * _percentScale / found).toStringAsFixed(_percentDigits);
}

void main(List<String> arguments) {
  final report = File(
    arguments.isEmpty ? 'coverage/lcov.info' : arguments.first,
  );
  if (!report.existsSync()) {
    stderr.writeln('Coverage file not found: ${report.path}');
    exitCode = 1;
    return;
  }

  var allFound = 0;
  var allHit = 0;
  var keptFound = 0;
  var keptHit = 0;
  for (final entry in parseLcov(report.readAsLinesSync()).entries) {
    final found = entry.value.lines.length;
    final hit = entry.value.lines.where((record) => record.hits > 0).length;
    allFound += found;
    allHit += hit;
    if (isCoverageExcluded(entry.key)) continue;
    keptFound += found;
    keptHit += hit;
  }

  stdout
    ..writeln(
      '## App test coverage (generated code and UI declarations excluded)',
    )
    ..writeln()
    ..writeln('| Metric | Result |')
    ..writeln('| --- | ---: |')
    ..writeln('| Lines hit | $keptHit |')
    ..writeln('| Lines found | $keptFound |')
    ..writeln('| Line coverage | ${_percent(keptHit, keptFound)}% |')
    ..writeln(
      '| Line coverage, nothing excluded | ${_percent(allHit, allFound)}% |',
    );
}

import 'dart:io';

import 'package:test/test.dart';

const _libDirectory = 'lib';
const _dartExtension = '.dart';

/// Each entry is a known deviation the rule still tolerates. Remove an entry when its line is fixed.
const _knownDeviations = <String>{
  'static double fraction(Decimal amount, Decimal over)',
  'startOfDayUtc(date ?? DateTime.now())',
};

final _rules = <String, RegExp>{
  'double in domain code (use Decimal)': RegExp(r'\bdouble\b'),
  '.toUtc() (use startOfDayUtc for dates)': RegExp(r'\.toUtc\(\)'),
  'DateTime.now() (inject a clock)': RegExp(r'\bDateTime\.now\(\)'),
  'Flutter or dart:ui import (domain is pure Dart)': RegExp(
    r"import\s+'(package:flutter|dart:ui)",
  ),
};

List<File> _domainSources() => Directory(_libDirectory)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith(_dartExtension))
    .toList();

bool _isComment(String line) => line.trimLeft().startsWith('//');

bool _isKnownDeviation(String line) =>
    _knownDeviations.any((deviation) => line.contains(deviation));

List<String> _violations(RegExp rule) {
  final found = <String>[];
  for (final file in _domainSources()) {
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (_isComment(line) || _isKnownDeviation(line)) continue;
      if (!rule.hasMatch(line)) continue;
      found.add('${file.path}:${i + 1}: ${line.trim()}');
    }
  }
  return found;
}

void main() {
  group('domain source conventions', () {
    for (final entry in _rules.entries) {
      test('no ${entry.key}', () {
        expect(_violations(entry.value), isEmpty);
      });
    }

    test('every known deviation still exists', () {
      final sources = _domainSources().map((file) => file.readAsStringSync());
      final text = sources.join('\n');
      final stale = _knownDeviations.where((entry) => !text.contains(entry));
      expect(stale, isEmpty);
    });
  });
}

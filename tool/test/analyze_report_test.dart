import 'dart:convert';

import 'package:test/test.dart';

import '../analyze_report.dart';

const _root = '/repo';

Map<String, Object?> _diagnostic({
  String code = canaryCode,
  String path = '$_root/$canaryPath',
  String? correction,
}) => {
  'code': code,
  'severity': 'INFO',
  'problemMessage': 'Banned.',
  'correctionMessage': ?correction,
  'location': {
    'file': path,
    'range': {
      'start': {'line': 3, 'column': 7},
    },
  },
};

String _json(List<Object?> diagnostics) =>
    jsonEncode({'version': 1, 'diagnostics': diagnostics});

List<String> _problems(String output, {int exitCode = 1}) =>
    analysisProblems(output: output, exitCode: exitCode, root: _root);

void main() {
  test('passes when the canary is the only finding', () {
    expect(_problems(_json([_diagnostic()])), isEmpty);
  });

  test('names the rule and place of every other finding', () {
    const path = '$_root/packages/domain/lib/a.dart';
    final problems = _problems(
      _json([
        _diagnostic(),
        _diagnostic(path: path, correction: 'Use normalizedID.'),
        _diagnostic(code: 'avoid_print', path: '/elsewhere/b.dart'),
      ]),
    );

    const inRepo = 'info - packages/domain/lib/a.dart:3:7';
    const outside = 'info - /elsewhere/b.dart:3:7';
    expect(problems, [
      '$inRepo - Banned. Use normalizedID. - seam_7',
      '$outside - Banned. - avoid_print',
    ]);
  });

  test('fails when the plugin did not report the canary', () {
    final problems = _problems(_json([]), exitCode: 0);

    expect(problems.single, contains('plugin did not run'));
  });

  test('fails on an exit code the canary alone does not explain', () {
    final problems = _problems(_json([_diagnostic()]), exitCode: 3);

    expect(problems.single, contains('exited 3'));
  });

  for (final output in ['', 'crash', '{}', '{"diagnostics": [{}]}']) {
    test('fails on the unreadable report "$output"', () {
      final problems = _problems(output, exitCode: 64);

      expect(problems.first, output);
      expect(problems.last, contains('without a readable report'));
    });
  }
}

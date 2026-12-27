import 'dart:io';

import 'package:test/test.dart';

import '../integration_plan.dart';
import '../main_failure_results.dart';

const _fixtures = 'test/support/main_failures';
const _done = '{"success":true,"type":"done","time":9}';
const _passingRun = [
  '{"suite":{"id":0,"path":"test/a_test.dart"},"type":"suite","time":0}',
  '{"test":{"id":1,"suiteID":0},"type":"testStart","time":0}',
  '{"testID":1,"result":"success","hidden":false,"type":"testDone","time":1}',
];

String _recorded(String name) =>
    File('$_fixtures/$name.jsonl').readAsStringSync();

List<String> _lines(String name) => _recorded(name).trim().split('\n');

List<String> _counts(JobResults results) => [
  for (final failure in results.failures.cast<FailedTests>())
    '${failure.file} ${failure.count}',
];

JobResults _domain(String text) =>
    parseTestResults(text, folder: 'packages/domain');

JobResults _flows(String text) =>
    parseFlowResults(text, platform: FlowPlatform.android);

void main() {
  const domainFailures = [
    'packages/domain/test/broken_test.dart 1',
    'packages/domain/test/mixed_test.dart 2',
  ];

  group('parseTestResults', () {
    test('counts load, assertion and thrown failures of dart test', () {
      final results = _domain(_recorded('dart'));

      expect(_counts(results), domainFailures);
      expect(results.finished, isTrue);
    });

    test('reports the absolute paths of flutter test from the root', () {
      final results = parseTestResults(_recorded('flutter'), folder: 'app');

      expect(_counts(results), [
        'app/test/broken_test.dart 1',
        'app/test/mixed_test.dart 2',
      ]);
      expect(results.finished, isTrue);
    });

    test('finds nothing in a passing run', () {
      final results = _domain([..._passingRun, _done].join('\n'));

      expect(results.failures, isEmpty);
      expect(results.finished, isTrue);
    });

    test('ignores an error reported after a test succeeded', () {
      const late = '{"testID":1,"error":"late","type":"error","time":2}';

      final results = _domain([..._passingRun, late, _done].join('\n'));

      expect(results.failures, isEmpty);
    });

    for (final (name, lastLines) in [
      ('has no done event', <String>[]),
      ('was interrupted', ['{"success":null,"type":"done"}']),
      ('ends in a broken line', ['{"success":false,"type":"do']),
      ('has a broken line before done', ['{"testID":', _done]),
    ]) {
      test('keeps the failures of a run that $name', () {
        final events = _lines('dart')..removeLast();

        final results = _domain([...events, ...lastLines].join('\n'));

        expect(_counts(results), domainFailures);
        expect(results.finished, isFalse);
      });
    }

    for (final text in ['', 'not json', '[1]']) {
      test('treats "$text" as not finished', () {
        final results = _domain(text);

        expect(results.failures, isEmpty);
        expect(results.finished, isFalse);
      });
    }
  });

  group('parseFlowResults', () {
    test('fails each declared flow that did not pass', () {
      final results = _flows(
        '{"groups":{"entries":["a","b"],"plans":["c"]},"passed":["b"]}',
      );

      expect(
        [
          for (final flow in results.failures.cast<FailedFlow>())
            '${flow.group} ${flow.name} ${flow.platform.name}',
        ],
        ['entries a android', 'plans c android'],
      );
      expect(results.finished, isTrue);
    });

    test('finds nothing when every declared flow passed', () {
      final results = _flows('{"groups":{"plans":["c"]},"passed":["c"]}');

      expect(results.failures, isEmpty);
      expect(results.finished, isTrue);
    });

    for (final text in ['', '{"groups":', '{"declared":{}}', '[]']) {
      test('treats "$text" as not finished', () {
        final results = _flows(text);

        expect(results.failures, isEmpty);
        expect(results.finished, isFalse);
      });
    }
  });

  group('latestResultFiles', () {
    test('takes the highest attempt of each job', () {
      final latest = latestResultFiles([
        'results-app-0.10.json',
        'results-app-0.9.json',
        'results-android-2.1.json',
        'results-tool.json',
        'lcov.info',
      ]);

      expect(latest, {
        'app-0': (name: 'results-app-0.10.json', attempt: 10),
        'android-2': (name: 'results-android-2.1.json', attempt: 1),
      });
    });
  });
}

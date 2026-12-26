import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

const _script = 'ci_gate.sh';
const _job = 'domain-tests';

Map<String, Object> _result(String result) => {'result': result};

String _needs({
  String? changes = 'success',
  String job = 'success',
  Map<String, String> outputs = const {},
}) => jsonEncode({
  if (changes != null) 'changes': {'result': changes, 'outputs': outputs},
  _job: _result(job),
});

Future<ProcessResult> _gate(String needs) =>
    Process.run('bash', [_script], environment: {'NEEDS': needs});

Future<void> _expectPass(String needs) async {
  final result = await _gate(needs);

  expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
  expect(result.stdout, isNot(contains('::error::')));
}

Future<void> _expectRejected(String needs, String error) async {
  final result = await _gate(needs);

  expect(result.exitCode, isNot(0));
  expect(result.stdout, contains('::error::$error'));
}

Future<void> _expectUnreadable(String needs) async {
  final result = await _gate(needs);

  expect(result.exitCode, isNot(0));
  expect(result.stderr, contains('error'));
}

void main() {
  test('passes and lists every job when all succeed', () async {
    final result = await _gate(_needs());

    expect(result.exitCode, 0);
    expect(LineSplitter.split(result.stdout as String), [
      'changes: success',
      '$_job: success',
    ]);
  });

  test('passes a skip that the changes job asked for', () async {
    await _expectPass(_needs(job: 'skipped', outputs: {_job: 'false'}));
  });

  final unaskedSkips = <String, Map<String, String>>{
    'no output': {},
    'only another job output': {'ocr-tests': 'false'},
    'an empty output': {_job: ''},
    "a 'true' output": {_job: 'true'},
  };
  for (final MapEntry(key: name, value: outputs) in unaskedSkips.entries) {
    test('rejects a skip with $name', () async {
      final needs = _needs(job: 'skipped', outputs: outputs);

      await _expectRejected(needs, '$_job ended with skipped');
    });
  }

  for (final bad in ['failure', 'cancelled', 'abandoned']) {
    test('rejects a $bad job even when it was not asked for', () async {
      final needs = _needs(job: bad, outputs: {_job: 'false'});

      await _expectRejected(needs, '$_job ended with $bad');
    });
  }

  for (final bad in ['failure', 'cancelled', 'skipped']) {
    test('rejects a $bad changes job', () async {
      final needs = _needs(changes: bad, outputs: {'changes': 'false'});

      await _expectRejected(needs, 'changes ended with $bad');
    });
  }

  test('rejects a missing changes job', () async {
    await _expectRejected(_needs(changes: null), 'changes ended with missing');
  });

  test('rejects a job without a result', () async {
    final needs = jsonEncode({
      'changes': _result('success'),
      _job: <String, Object>{},
    });

    await _expectRejected(needs, '$_job ended with null');
  });

  final unreadable = <String, String>{
    'empty': '',
    'blank': '  \n',
    'invalid JSON': '{"changes":',
    'a JSON list': '[]',
    'null': 'null',
    'two JSON objects': '${_needs()}${_needs()}',
    'a job that is not an object': '{"changes": "success"}',
  };
  for (final MapEntry(key: name, value: needs) in unreadable.entries) {
    test('fails when NEEDS is $name', () async {
      await _expectUnreadable(needs);
    });
  }
}

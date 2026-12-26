import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _directory = '../.github/workflows';
const _gatedWorkflows = {
  'quality.yml': 'Quality',
  'integration.yml': 'Integration',
  'security.yml': 'Security',
};
const _concurrencyWorkflows = [
  'quality.yml',
  'integration.yml',
  'security.yml',
  'platform.yml',
];
const _uniquePerPush =
    r'-${{ github.event.pull_request.number || github.run_id }}';
final _changesOutput = RegExp(r'needs\.changes\.outputs\.([\w-]+)');

YamlMap _workflow(String file) =>
    loadYaml(File('$_directory/$file').readAsStringSync()) as YamlMap;

Map<String, YamlMap> _jobs(String file) =>
    (_workflow(file)['jobs'] as YamlMap).cast<String, YamlMap>();

Set<String> _needs(YamlMap job) => switch (job['needs']) {
  final YamlList list => {...list.cast<String>()},
  final String single => {single},
  _ => {},
};

Iterable<String> _outputsInCondition(YamlMap job) => _changesOutput
    .allMatches('${job['if'] ?? ''}')
    .map((match) => match.group(1)!);

void main() {
  for (final MapEntry(key: file, value: name) in _gatedWorkflows.entries) {
    group(file, () {
      late Map<String, YamlMap> jobs;
      late MapEntry<String, YamlMap> gate;

      setUp(() {
        jobs = _jobs(file);
        gate = jobs.entries.singleWhere((job) => job.value['name'] == name);
      });

      test('has a $name job that always runs the gate on every job', () {
        final others = jobs.keys.toSet()..remove(gate.key);
        final step = (gate.value['steps'] as YamlList).last as YamlMap;

        expect(gate.value['if'], 'always()');
        expect(_needs(gate.value), others);
        expect(step['run'], 'tool/ci_gate.sh');
        expect(step['env'], {'NEEDS': r'${{ toJSON(needs) }}'});
      });

      test('names each condition output after its job', () {
        final outputs = (jobs['changes']!['outputs'] as YamlMap).keys;
        final conditional = jobs.entries.where(
          (job) => _outputsInCondition(job.value).isNotEmpty,
        );

        expect(conditional, isNotEmpty);
        for (final MapEntry(key: id, value: job) in conditional) {
          expect(_outputsInCondition(job), everyElement(id), reason: id);
          expect(outputs, contains(id), reason: id);
        }
      });
    });
  }

  for (final file in _concurrencyWorkflows) {
    test('$file never cancels or drops a push run', () {
      final concurrency = _workflow(file)['concurrency'] as YamlMap;

      expect(concurrency['group'], endsWith(_uniquePerPush));
      expect(concurrency['cancel-in-progress'], isTrue);
    });
  }
}

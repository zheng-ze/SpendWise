import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../ci_plan.dart';

import 'support/memory_files.dart';

const _directory = '../.github/workflows';
const _gatedWorkflows = {
  'quality.yml': 'Quality',
  'integration.yml': 'Integration',
  'security.yml': 'Security',
};
const _uniquePerPush =
    r'-${{ github.event.pull_request.number || github.run_id }}';
const _analyzeScript = 'analyze_changed.sh';
const Set<String> _booleans = {'true', 'false'};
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

Iterable<String> _outputsIn(Object? yaml) =>
    _changesOutput.allMatches('$yaml').map((match) => match.group(1)!);

Iterable<String> _outputsInCondition(YamlMap job) => _outputsIn(job['if']);

Map<String, String> _planned(String file) {
  final workflow = Workflow.values.byName(file.split('.').first);
  final plan = planFor(
    changed: null,
    packages: const [],
    files: const MemoryFiles({}),
  );
  return plan.outputs(workflow);
}

Iterable<String> _plannedConditions(String file) => [
  for (final MapEntry(:key, :value) in _planned(file).entries)
    if (_booleans.contains(value)) key,
];

Future<ProcessResult> _analyze(List<String> arguments) =>
    Process.run('bash', [_analyzeScript, ...arguments]);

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

      test('declares exactly the outputs the plan prints', () {
        final declared = jobs['changes']!['outputs'] as YamlMap;
        final planned = _planned(file).keys;

        expect(declared.keys, unorderedEquals(planned));
        for (final key in planned) {
          expect(declared[key], '\${{ steps.plan.outputs.$key }}');
        }
        expect(planned, containsAll(_outputsIn(jobs.values.toList()).toSet()));
      });

      test('has a job reading every condition the plan prints', () {
        for (final id in _plannedConditions(file)) {
          final job = jobs[id];

          expect(job, isNotNull, reason: id);
          expect(_outputsIn(job), contains(id), reason: id);
          final condition = "needs.changes.outputs.$id == 'true'";
          expect(job!['if'], anyOf(condition, 'always()'), reason: id);
        }
      });

      test('asks the plan for its own workflow', () {
        final step = (jobs['changes']!['steps'] as YamlList).last as YamlMap;
        final workflow = file.split('.').first;

        expect(step['id'], 'plan');
        expect(step['run'], contains('--workflow $workflow '));
      });
    });
  }

  for (final file in _gatedWorkflows.keys) {
    test('$file never cancels or drops a push run', () {
      final concurrency = _workflow(file)['concurrency'] as YamlMap;

      expect(concurrency['group'], endsWith(_uniquePerPush));
      expect(concurrency['cancel-in-progress'], isTrue);
    });
  }

  group('integration.yml', () {
    const file = 'integration.yml';

    test('compares a push with the commit before it', () {
      final steps = _jobs(file)['changes']!['steps'] as YamlList;
      final environment = (steps.last as YamlMap)['env'] as YamlMap;

      expect(environment['BASE'], contains('|| github.event.before }}'));
    });

    test('also runs on a schedule, which has no base', () {
      final triggers = _workflow(file)['on'] as YamlMap;

      expect(triggers['schedule'], isNotEmpty);
    });
  });

  group('$_analyzeScript rejects', () {
    for (final (arguments, message) in [
      (<String>[], 'usage:'),
      (['--packages', 'tool'], 'usage:'),
      (['--all', '--staged'], 'usage:'),
      (['--all', '--verbose'], 'usage:'),
      (['--all', '--packages', ' '], 'usage:'),
      (['--all', '--packages', ''], '--packages needs a list'),
      (['--all', '--packages', 'tool nowhere'], "unknown package 'nowhere'"),
      (['--all', '--packages', '#'], "unknown package '#'"),
    ]) {
      test('$arguments', () async {
        final result = await _analyze(arguments);

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains(message));
        expect(result.stdout, isNot(contains('analyze:')));
      });
    }
  });
}

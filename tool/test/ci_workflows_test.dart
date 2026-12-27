import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../ci_plan.dart';
import '../main_failure_report.dart';
import '../repo_packages.dart';

import 'support/memory_files.dart';
import 'support/repository_files.dart';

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
const _reportJob = 'main-failures';
const _reportedWorkflows = ['quality.yml', 'integration.yml'];
const _upload = 'actions/upload-artifact@';
const _download = 'actions/download-artifact@';
const _resultPrefix = 'results-';
const _attempt = r'.${{ github.run_attempt }}';
const _flowResults =
    r'results="app/build/integration/${{ matrix.platform }}/results.json"';
final _testCommand = RegExp(
  r'(dart|flutter) test |test_with_coverage|dart tool/integration\.dart',
);
final _matrixValue = RegExp(r'\$\{\{ matrix\.(\w+) \}\}');
final _variable = RegExp(r'\$(\w+)');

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

CiPlan _mainPlan() {
  const files = RepositoryFiles();
  return planFor(
    changed: null,
    packages: repoPackages(files.read),
    files: files,
  );
}

List<YamlMap> _steps(YamlMap job) =>
    (job['steps'] as YamlList).cast<YamlMap>().toList();

List<Map<Object?, Object?>> _matrixOf(YamlMap job, String file) {
  final strategy = job['strategy'] as YamlMap?;
  final include = (strategy?['matrix'] as YamlMap?)?['include'];
  if (include == null) return const [{}];
  final output = _changesOutput.firstMatch('$include')!.group(1)!;
  final workflow = Workflow.values.byName(file.split('.').first);
  final json = _mainPlan().outputs(workflow)[output]!;
  return (jsonDecode(json) as List<Object?>).cast();
}

String _expanded(String text, Map<Object?, Object?> matrix) =>
    text.replaceAllMapped(_matrixValue, (match) => '${matrix[match[1]]}');

YamlMap _settings(YamlMap step) => step['with'] as YamlMap;

Iterable<YamlMap> _resultUploads(YamlMap job) => _steps(job).where(
  (step) =>
      '${step['uses']}'.startsWith(_upload) &&
      '${_settings(step)['name']}'.startsWith(_resultPrefix),
);

String _writtenName(YamlMap step) {
  final env = (step['env'] as YamlMap?) ?? YamlMap();
  return '${step['run']}'.replaceAllMapped(_variable, (match) {
    if (match[1] == 'GITHUB_RUN_ATTEMPT') return r'${{ github.run_attempt }}';
    return '${env[match[1]] ?? match[0]}';
  });
}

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
        final others = jobs.keys.toSet()..removeAll([gate.key, _reportJob]);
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

  for (final file in _reportedWorkflows) {
    group('$file results', () {
      late Map<String, YamlMap> jobs;
      late Iterable<YamlMap> testing;

      setUp(() {
        jobs = _jobs(file);
        testing = jobs.values.where(
          (job) => _steps(
            job,
          ).any((step) => _testCommand.hasMatch('${step['run']}')),
        );
      });

      test('are uploaded under the names the report expects', () {
        final workflow = Workflow.values.byName(file.split('.').first);
        final expected = [
          for (final job in expectedJobs(workflow, _mainPlan())) job.name,
        ];

        final uploaded = [
          for (final job in testing)
            for (final upload in _resultUploads(job))
              for (final matrix in _matrixOf(job, file))
                _expanded('${_settings(upload)['name']}', matrix),
        ];

        expect(
          uploaded,
          unorderedEquals([
            for (final name in expected) '$_resultPrefix$name$_attempt',
          ]),
        );
      });

      test('are uploaded on every push without failing the job', () {
        expect(testing, isNotEmpty);
        for (final job in testing) {
          final upload = _resultUploads(job).single;
          final settings = _settings(upload);

          expect(upload['if'], "always() && github.event_name == 'push'");
          expect(upload['continue-on-error'], isTrue);
          expect(settings['if-no-files-found'], 'ignore');
          expect(settings['retention-days'], 30);
          expect(
            settings['path'],
            '\${{ runner.temp }}/${settings['name']}.json',
          );
        }
      });

      test('are written to the uploaded file', () {
        for (final job in testing) {
          final name = _settings(_resultUploads(job).single)['name'];
          final written =
              r'"$RUNNER_TEMP/'
              '$name.json"';
          final writer = _steps(
            job,
          ).singleWhere((step) => _writtenName(step).contains('$name.json'));

          expect(
            _writtenName(writer),
            anyOf(
              contains('--file-reporter=json:\$RUNNER_TEMP/$name.json'),
              allOf(
                contains(_flowResults),
                contains('cp "\$results" $written'),
              ),
            ),
          );
        }
      });

      test('are reported by a job the gate does not wait for', () {
        final report = jobs[_reportJob]!;
        final steps = _steps(report);
        final download = steps.singleWhere(
          (step) => '${step['uses']}'.startsWith(_download),
        );
        final run = steps.last;
        final env = run['env'] as YamlMap;

        expect(_needs(report), {'gate'});
        expect(
          report['if'],
          "always() && github.event_name == 'push' && "
          "needs.gate.result != 'success'",
        );
        expect(report['timeout-minutes'], 10);
        expect(report['permissions'], {
          'contents': 'read',
          'pull-requests': 'write',
        });
        expect(report['concurrency'], {
          'group': r'main-failures-${{ github.sha }}',
          'cancel-in-progress': false,
        });
        expect(_settings(steps.first)['fetch-depth'], 0);
        expect(download['with'], {
          'pattern': '$_resultPrefix*',
          'merge-multiple': true,
          'path': r'${{ runner.temp }}/results',
        });
        expect(run['run'], contains('dart tool/main_failures.dart'));
        expect(run['run'], contains('--workflow ${file.split('.').first} '));
        expect(run['run'], isNot(contains(r'${{')));
        expect(env['GH_TOKEN'], r'${{ github.token }}');
        expect(env['BASE'], r'${{ github.event.before }}');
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

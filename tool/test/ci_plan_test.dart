import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../ci_plan.dart';
import '../ci_rules.dart';
import '../flow_shards.dart';
import '../git_changed.dart';
import '../repo_packages.dart';

import 'support/flow_repository.dart';
import 'support/memory_files.dart';
import 'support/repository_files.dart';
import 'support/temp_repo.dart';

const _packages = [
  RepoPackage(path: 'packages/domain', name: 'domain'),
  RepoPackage(path: 'packages/analysis', name: 'analysis'),
  RepoPackage(path: 'packages/test_support', name: 'test_support'),
  RepoPackage(path: 'packages/spendwise_lints', name: 'spendwise_lints'),
  RepoPackage(path: 'packages/ocr', name: 'ocr'),
  RepoPackage(path: 'app', name: 'spendwise'),
  RepoPackage(path: 'tool', name: 'spendwise_tool'),
];
const _everyPackage =
    'packages/domain packages/analysis packages/test_support '
    'packages/spendwise_lints packages/ocr app tool';
const _orientationTest = 'test/platform/orientation_config_test.dart';
const _schemaTest = 'test/persistence/schema_snapshot_test.dart';
const _screenTest = 'test/screen_test.dart';
const List<String> _everyAppTest = [_schemaTest, _orientationTest, _screenTest];
const _reachedPlatforms = ['android', 'linux'];
const _allPlatforms = ['ios', 'android', 'macos', 'linux', 'windows'];

String _dependsOn(List<String> paths) => [
  'dependencies:',
  for (final path in paths) ...['  $path:', '    path: ../$path'],
  '',
].join('\n');

const _appPubspec = '''
dependencies:
  analysis:
    path: ../packages/analysis
  ocr:
    path: ../packages/ocr
  path: ^1.9.1
dev_dependencies:
  build_runner: ^2.0.0
''';

Map<String, String> _repository() => {
  'packages/domain/pubspec.yaml': _dependsOn(['test_support']),
  'packages/analysis/pubspec.yaml': _dependsOn(['domain']),
  'packages/test_support/pubspec.yaml': _dependsOn(['domain']),
  'app/pubspec.yaml': _appPubspec,
  'packages/domain/lib/money.dart': '',
  'packages/domain/lib/unused.dart': '',
  'packages/domain/test/money_test.dart': "import 'package:domain/money.dart';",
  'packages/analysis/lib/summary.dart': "import 'package:domain/money.dart';",
  'packages/analysis/test/summary_test.dart':
      "import 'package:analysis/summary.dart';",
  'packages/ocr/lib/ocr.dart': '',
  'packages/ocr/test/ocr_test.dart': "import 'package:ocr/ocr.dart';",
  'packages/ocr/test/fixtures_corpus_test.dart': '',
  ...flowEntryFiles(),
  'app/lib/main.dart': "import 'screen.dart';",
  'app/lib/screen.dart': '',
  'app/lib/unreached.dart': '',
  'app/lib/persistence/database/database.dart': '',
  'app/test/screen_test.dart': "import '../lib/screen.dart';",
  'app/$_orientationTest': '',
  'app/$_schemaTest': '',
  'app/integration_test/app_test.dart': "import 'package:spendwise/main.dart';",
  'tool/ci_plan.dart': "import 'ci_rules.dart';",
  'tool/ci_rules.dart': '',
  'tool/integration.dart':
      "import 'ci_plan.dart';\nimport 'integration_devices.dart';",
  'tool/integration_devices.dart': "import 'stop_process.dart';",
  'tool/stop_process.dart': '',
  'tool/conventions.dart': '',
  'packages/analysis/test/generated/share_cases.g.dart': '',
  'packages/analysis/test/proof_cases_test.dart':
      "import 'generated/share_cases.g.dart';",
};

CiPlan _plan(Set<String>? changed, {Map<String, String>? repository}) =>
    planFor(
      changed: changed,
      packages: _packages,
      files: MemoryFiles(repository ?? _repository()),
    );

Map<String, String> _quality(
  Set<String>? changed, {
  Map<String, String>? repository,
}) => _plan(changed, repository: repository).outputs(Workflow.quality);

List<Map<String, dynamic>> _decoded(String json) =>
    (jsonDecode(json) as List<dynamic>).cast<Map<String, dynamic>>();

List<String> _platformsOf(Set<String>? changed) {
  final outputs = _plan(changed).outputs(Workflow.integration);
  final jobs = _decoded(outputs['flow-matrix']!);
  return {for (final job in jobs) job['platform'] as String}.toList();
}

List<String> _appTests(Set<String>? changed) => [
  for (final shard in _decoded(_quality(changed)['app-shards']!))
    ...(shard['files'] as String).split(' '),
];

Map<String, String> _repositoryWithAppTests(int count) => {
  for (var i = 0; i < count; i++)
    'app/test/t${'$i'.padLeft(3, '0')}_test.dart': '',
};

List<Map<String, dynamic>> _shardsFor(int count) {
  final repository = _repositoryWithAppTests(count);
  final outputs = _quality(null, repository: repository);
  return _decoded(outputs['app-shards']!);
}

void _expectEverything(Map<String, String> outputs) {
  expect(outputs['packages'], _everyPackage);
  expect(outputs['domain-files'], 'test/money_test.dart');
  expect(
    outputs['analysis-files'],
    'test/proof_cases_test.dart test/summary_test.dart',
  );
  expect(
    outputs['ocr-files'],
    'test/fixtures_corpus_test.dart test/ocr_test.dart',
  );
  for (final key in [
    'format',
    'analyze',
    'generated-code',
    'tool-tests',
    'lint-plugin-tests',
    'domain-tests',
    'analysis-tests',
    'ocr-tests',
    'app-tests',
  ]) {
    expect(outputs[key], 'true', reason: key);
  }
  expect(outputs['hygiene'], 'false');
}

void _expectOnly(Map<String, String> outputs, Set<String> jobs) {
  for (final key in [
    'format',
    'analyze',
    'generated-code',
    'hygiene',
    'tool-tests',
    'lint-plugin-tests',
    'domain-tests',
    'analysis-tests',
    'ocr-tests',
    'app-tests',
    'app-coverage',
    'proofs',
  ]) {
    expect(outputs[key], '${jobs.contains(key)}', reason: key);
  }
}

Map<String, String> _parsedOutputs(ProcessResult result) => {
  for (final line in const LineSplitter().convert(result.stdout as String))
    line.substring(0, line.indexOf('=')): line.substring(line.indexOf('=') + 1),
};

Future<Directory> _committedRepository() async {
  final repo = await indexedRepo('ci_plan', {
    'tool/packages.txt': 'app\n',
    'app/pubspec.yaml': 'name: spendwise\n',
    'app/lib/screen.dart': '',
    'app/lib/gone.dart': '',
    'app/test/screen_test.dart': "import '../lib/screen.dart';",
    'app/test/gone_test.dart': "import '../lib/gone.dart';",
  });
  await git(repo, ['commit', '-qm', 'base']);
  return repo;
}

void main() {
  final cli = File('ci_plan.dart').absolute.path;

  group('without a base', () {
    test('selects every test and job', () {
      final outputs = _quality(null);

      _expectEverything(outputs);
      expect(outputs['app-coverage'], 'false');
      expect(_appTests(null), _everyAppTest);
    });

    test('runs every flow, the arm64 build and the lockfile check', () {
      final plan = _plan(null);

      expect(_platformsOf(null), _allPlatforms);
      expect(plan.outputs(Workflow.integration)['arm64'], 'true');
      expect(plan.outputs(Workflow.security), {'lockfile-integrity': 'true'});
    });
  });

  group('Lean proofs', () {
    test('a proof change runs the proofs and hygiene only', () {
      const path = 'proofs/SpendWise/Shares/Model.lean';
      final outputs = _quality({path});

      _expectOnly(outputs, {'proofs', 'hygiene'});
      expect(outputs['packages'], isEmpty);
      expect(_platformsOf({path}), isEmpty);
    });

    test('the proofs guide runs no proof', () {
      expect(_quality({'proofs/README.md'})['proofs'], 'false');
    });

    test('the generated cases run the proofs and the analysis tests', () {
      final outputs = _quality({
        'packages/analysis/test/generated/share_cases.g.dart',
      });

      expect(outputs['proofs'], 'true');
      expect(outputs['analysis-tests'], 'true');
      expect(outputs['analysis-files'], 'test/proof_cases_test.dart');
    });

    test('unrelated Dart runs no proof', () {
      expect(_quality({'packages/domain/lib/money.dart'})['proofs'], 'false');
    });

    test('the proof workflow runs the proofs and not the package tests', () {
      final outputs = _quality({'.github/workflows/proofs.yml'});

      _expectOnly(outputs, {'proofs', 'hygiene', 'tool-tests'});
    });

    test('a push to main, which has no base, runs no proof', () {
      expect(_quality(null)['proofs'], 'false');
    });
  });

  group('documentation', () {
    test('runs hygiene only', () {
      final outputs = _quality({'docs/SPEC.md', '.greptile/files.md'});

      expect(outputs['hygiene'], 'true');
      expect(outputs['packages'], isEmpty);
      expect(outputs['app-shards'], '[]');
      for (final key in [
        'format',
        'analyze',
        'generated-code',
        'tool-tests',
        'app-tests',
      ]) {
        expect(outputs[key], 'false', reason: key);
      }
    });

    test('runs no flow', () {
      final plan = _plan({'README.md'});

      expect(plan.outputs(Workflow.integration), {
        'flows': 'false',
        'flow-matrix': '[]',
        'arm64': 'false',
      });
    });

    test('runs tool and plugin tests for the banned-pattern tracker', () {
      final outputs = _quality({'docs/BANNED.md'});

      expect(outputs['tool-tests'], 'true');
      expect(outputs['lint-plugin-tests'], 'true');
      expect(outputs['hygiene'], 'true');
      expect(outputs['analyze'], 'false');
    });

    test('runs hygiene for an empty change', () {
      expect(_quality({})['hygiene'], 'true');
    });
  });

  test('dependency changes run everything on every platform', () {
    final changed = {'pubspec.lock'};

    _expectEverything(_quality(changed));
    expect(_platformsOf(changed), _allPlatforms);
    expect(_plan(changed).outputs(Workflow.security), {
      'lockfile-integrity': 'true',
    });
  });

  group('planner imports run everything, with the flows on Linux', () {
    for (final path in ['tool/ci_plan.dart', 'tool/ci_rules.dart']) {
      test(path, () {
        _expectEverything(_quality({path}));
        expect(_platformsOf({path}), ['linux']);
      });
    }
  });

  group('flow runner imports run everything on every platform', () {
    for (final path in [
      'tool/integration.dart',
      'tool/stop_process.dart',
      'tool/packages.txt',
      'tool/ci_gate.sh',
    ]) {
      test(path, () {
        _expectEverything(_quality({path}));
        expect(_platformsOf({path}), _allPlatforms);
      });
    }
  });

  group('general tooling', () {
    for (final path in [
      'tool/conventions.dart',
      'tool/test/ci_plan_test.dart',
      'tool/analyze_changed.sh',
    ]) {
      test('$path runs tool tests, format and analysis only', () {
        final outputs = _quality({path});

        _expectOnly(outputs, {'format', 'analyze', 'tool-tests'});
        expect(outputs['packages'], _everyPackage);
        expect(_platformsOf({path}), isEmpty);
      });
    }

    test('adds its jobs to those of a package edit', () {
      final changed = {
        'tool/conventions.dart',
        'packages/domain/lib/money.dart',
      };

      final outputs = _quality(changed);

      _expectOnly(outputs, {
        'format',
        'analyze',
        'generated-code',
        'tool-tests',
        'domain-tests',
        'analysis-tests',
      });
      expect(outputs['packages'], _everyPackage);
    });
  });

  group('repository automation', () {
    for (final path in [
      '.github/ISSUE_TEMPLATE/ticket.yml',
      '.github/dependabot.yml',
      '.github/zizmor.yml',
      '.github/workflows/security.yml',
      '.github/workflows/pull-request-text.yml',
      '.githooks/pre-commit',
      '.gitignore',
      'app/ios/.gitignore',
    ]) {
      test('$path runs tool tests and hygiene only', () {
        final outputs = _quality({path});

        _expectOnly(outputs, {'tool-tests', 'hygiene'});
        expect(outputs['packages'], isEmpty);
        expect(_platformsOf({path}), isEmpty);
      });
    }

    test('the security workflow still checks the lockfile', () {
      final plan = _plan({'.github/workflows/security.yml'});

      expect(plan.outputs(Workflow.security), {'lockfile-integrity': 'true'});
    });
  });

  group('CI and analysis options run everything but the flows', () {
    for (final path in [
      'analysis_options.yaml',
      'app/analysis_options.yaml',
      'tool/analysis_options.yaml',
      '.github/workflows/quality.yml',
    ]) {
      test(path, () {
        _expectEverything(_quality({path}));
        expect(_platformsOf({path}), isEmpty);
      });
    }
  });

  group('the real repository', () {
    const files = RepositoryFiles();

    List<String> platformsFor(String path) {
      final plan = planFor(
        changed: {path},
        packages: repoPackages(files.read),
        files: files,
      );
      final outputs = plan.outputs(Workflow.integration);
      final jobs = _decoded(outputs['flow-matrix']!);
      return {for (final job in jobs) job['platform'] as String}.toList();
    }

    test('has both tooling entry points', () {
      expect(
        {plannerEntryPoint, runnerEntryPoint}.map(files.read),
        everyElement(isNotNull),
      );
    });

    for (final path in [
      'tool/git_changed.dart',
      'tool/integration_plan.dart',
      'tool/flow_shards.dart',
      'tool/stop_process.dart',
    ]) {
      test('runs the flows on every platform for $path', () {
        expect(platformsFor(path), _allPlatforms);
      });
    }

    for (final path in [
      'tool/repo_files.dart',
      'tool/repo_packages.dart',
      'tool/line_matches.dart',
      'tool/flow_selection.dart',
      'tool/ui_units.dart',
    ]) {
      test('runs the flows on Linux for $path', () {
        expect(platformsFor(path), ['linux']);
      });
    }

    for (final path in [
      'tool/conventions.dart',
      'tool/ui_layers.dart',
      'tool/findings.dart',
      'tool/import_chains.dart',
      'tool/source_roots.dart',
    ]) {
      test('runs no flow for $path', () {
        expect(platformsFor(path), isEmpty);
      });
    }
  });

  test('an unrecognised path runs everything on every platform', () {
    final changed = {'app/assets/fonts/font.ttf'};

    _expectEverything(_quality(changed));
    expect(_platformsOf(changed), _allPlatforms);
  });

  test('the lint plugin reanalyzes every package without package tests', () {
    final outputs = _quality({'packages/spendwise_lints/lib/rule.dart'});

    expect(outputs['packages'], _everyPackage);
    expect(outputs['format'], 'true');
    expect(outputs['lint-plugin-tests'], 'true');
    expect(outputs['tool-tests'], 'true');
    expect(outputs['generated-code'], 'false');
    expect(outputs['app-tests'], 'false');
    expect(outputs['domain-tests'], 'false');
  });

  group('Dart source', () {
    test('selects the tests that reach it across packages', () {
      final outputs = _quality({'packages/domain/lib/money.dart'});

      expect(outputs['domain-files'], 'test/money_test.dart');
      expect(outputs['analysis-files'], 'test/summary_test.dart');
      expect(outputs['app-tests'], 'false');
      expect(outputs['ocr-tests'], 'false');
    });

    test('selects dependent packages for analysis', () {
      final outputs = _quality({'packages/domain/lib/money.dart'});

      expect(
        outputs['packages'],
        'packages/domain packages/analysis packages/test_support app',
      );
      expect(outputs['generated-code'], 'true');
      expect(outputs['tool-tests'], 'true');
      expect(outputs['lint-plugin-tests'], 'false');
    });

    test('selects the packages that depend on a changed one', () {
      final outputs = _quality({'packages/ocr/test/ocr_test.dart'});

      expect(outputs['packages'], 'packages/ocr app');
    });

    test('runs the whole domain package for an edited lib file that no test '
        'reaches', () {
      final outputs = _quality({'packages/domain/lib/unused.dart'});

      expect(outputs['domain-tests'], 'true');
      expect(outputs['domain-files'], isEmpty);
    });

    test('runs the whole analysis package for an unreached lib file', () {
      final outputs = _quality({'packages/analysis/lib/unused.dart'});

      expect(outputs['analysis-tests'], 'true');
      expect(outputs['analysis-files'], isEmpty);
    });

    test('gates app coverage for an edited lib file that no test reaches', () {
      final outputs = _quality({'app/lib/unreached.dart'});

      expect(outputs['app-coverage'], 'true');
      expect(outputs['app-tests'], 'false');
      expect(outputs['app-shards'], '[]');
    });

    test('does not gate app coverage for a test edit', () {
      final outputs = _quality({'app/test/screen_test.dart'});

      expect(outputs['app-coverage'], 'false');
      expect(_appTests({'app/test/screen_test.dart'}), [_screenTest]);
    });

    test('runs the flows on a phone and a desktop when a flow reaches it', () {
      expect(_platformsOf({'app/lib/screen.dart'}), _reachedPlatforms);
    });

    test('runs no flow when no flow reaches it', () {
      expect(_platformsOf({'app/lib/unreached.dart'}), isEmpty);
    });

    test('runs every platform for platform-dependent Dart', () {
      const path = 'app/lib/persistence/database/database.dart';

      expect(_platformsOf({path}), _allPlatforms);
    });

    test('drops a deleted test from the lists', () {
      final outputs = _quality({'packages/domain/test/removed_test.dart'});

      expect(outputs['domain-files'], isEmpty);
      expect(outputs['domain-tests'], 'false');
    });

    test('keeps only the new name of a renamed test', () {
      final tests = _appTests({
        'app/test/old_name_test.dart',
        'app/test/screen_test.dart',
      });

      expect(tests, [_screenTest]);
    });

    test('selects the importers of a deleted file', () {
      final repository = _repository()..remove('app/lib/screen.dart');

      final outputs = _quality({'app/lib/screen.dart'}, repository: repository);

      expect(outputs['app-shards'], contains(_screenTest));
    });
  });

  group('platform folders', () {
    for (final platform in _allPlatforms) {
      test('$platform runs its own flows', () {
        expect(_platformsOf({'app/$platform/Runner/file'}), [platform]);
      });
    }

    test('ios runs the orientation test', () {
      expect(_appTests({'app/ios/Runner/Info.plist'}), [_orientationTest]);
    });

    test('a folder without a mapped test still analyzes the app', () {
      final outputs = _quality({'app/linux/CMakeLists.txt'});

      expect(outputs['packages'], 'app');
      expect(outputs['app-tests'], 'false');
    });
  });

  test('schema snapshots run the snapshot test', () {
    final changed = {'app/drift_schemas/drift_schema_v1.json'};

    expect(_appTests(changed), [_schemaTest]);
    expect(_platformsOf(changed), isEmpty);
  });

  test('OCR fixtures run the corpus test', () {
    final outputs = _quality({'packages/ocr/test/fixtures/receipt.png'});

    expect(outputs['ocr-files'], 'test/fixtures_corpus_test.dart');
    expect(outputs['ocr-tests'], 'true');
  });

  test('test configuration runs every test of its package', () {
    final tests = _appTests({'app/test/flutter_test_config.dart'});

    expect(tests, _everyAppTest);
  });

  test('a helper of the test configuration runs every test of its package', () {
    final repository = _repository()
      ..['app/test/flutter_test_config.dart'] = "import 'support/setup.dart';"
      ..['app/test/support/setup.dart'] = '';
    final outputs = _quality({
      'app/test/support/setup.dart',
    }, repository: repository);
    final shard = _decoded(outputs['app-shards']!).single;

    expect(shard['files'], _everyAppTest.join(' '));
    expect(outputs['domain-tests'], 'false');
  });

  test('a change that matches several rows selects their union', () {
    final changed = {
      'docs/SPEC.md',
      'app/ios/Runner/Info.plist',
      'app/lib/screen.dart',
    };

    expect(_appTests(changed), [_orientationTest, _screenTest]);
    expect(_platformsOf(changed), ['ios', ..._reachedPlatforms]);
  });

  group('app shards', () {
    for (final (files, shards) in [
      (0, 0),
      (1, 1),
      (34, 1),
      (35, 2),
      (272, 8),
      (300, 8),
    ]) {
      test('splits $files files into $shards jobs', () {
        expect(_shardsFor(files), hasLength(shards));
      });
    }

    test('deals sorted files round-robin', () {
      final shards = _shardsFor(35);

      expect(shards[1]['index'], 1);
      expect(shards[1]['files'], startsWith('test/t001_test.dart test/t003'));
    });

    test('gives every file to exactly one shard', () {
      final dealt = [
        for (final shard in _shardsFor(300))
          ...(shard['files'] as String).split(' '),
      ];

      expect(dealt.toSet(), hasLength(300));
      expect(dealt, hasLength(300));
    });
  });

  test('the flow matrix describes each job', () {
    final outputs = _plan({'app/linux/main.cc'}).outputs(Workflow.integration);
    final jobs = _decoded(outputs['flow-matrix']!);

    expect(outputs['flows'], 'true');
    expect(jobs.map((job) => job['shard']), [1]);
    expect(jobs.first, {
      'platform': 'linux',
      'name': 'Linux',
      'runner': 'ubuntu-24.04',
      'wrapper': 'xvfb-run --auto-servernum',
      'shard': 1,
      'groups': coreGroup,
    });
  });

  test('every platform has its runner', () {
    final outputs = _plan(null).outputs(Workflow.integration);
    final runners = {
      for (final job in _decoded(outputs['flow-matrix']!))
        job['name']: job['runner'],
    };

    expect(runners, {
      'iOS': 'macos-26',
      'Android': 'ubuntu-24.04',
      'macOS': 'macos-26',
      'Linux': 'ubuntu-24.04',
      'Windows': 'windows-2022',
    });
  });

  group('flow groups', () {
    const budgetsScreen = 'app/lib/ui/budgets/budgets_screen.dart';

    Map<String, String> repository() => {..._repository(), ...flowRepository()};

    Map<String, String> integration(Set<String> changed) =>
        _plan(changed, repository: repository()).outputs(Workflow.integration);

    Map<String, List<String>> jobs(Set<String> changed) => {
      for (final job in _decoded(integration(changed)['flow-matrix']!))
        '${job['platform']} ${job['shard']}': (job['groups'] as String).split(
          ',',
        ),
    };

    test('drop empty shards and keep the number of the others', () {
      expect(jobs({budgetsScreen}), {
        'android 1': ['budgets'],
        'android 2': ['entries'],
        'linux 1': ['entries', 'budgets'],
      });
    });

    test('are the core group on a runner platform and not on the others', () {
      final selected = jobs({'app/ios/Runner/file', budgetsScreen});

      expect(selected['ios 1'], [coreGroup]);
      expect(selected['android 2'], ['entries']);
      expect(selected['linux 1'], ['entries', 'budgets']);
      expect(selected.keys, isNot(contains('macos 1')));
    });

    test('are the core group for platform-dependent Dart', () {
      final selected = jobs({'app/lib/persistence/database/database.dart'});

      expect(selected['macos 1'], [coreGroup]);
    });

    test('are the core group on Linux for shared code without UI', () {
      expect(jobs({'app/lib/ledger/ledger.dart'}), {
        'linux 1': [coreGroup],
      });
    });

    test('are the core group on a phone and a desktop for shared UI', () {
      expect(jobs({'app/lib/ui/shell/shell.dart'}), {
        'android 1': [coreGroup],
        'linux 1': [coreGroup],
      });
    });

    test('run on Linux only for analysis code of one feature', () {
      expect(jobs({'packages/analysis/lib/budget_spend.dart'}), {
        'linux 1': ['entries', 'budgets'],
      });
    });

    test('are every group on every platform without a base', () {
      final outputs = _plan(null).outputs(Workflow.integration);
      final planned = <String, List<String>>{};
      for (final job in _decoded(outputs['flow-matrix']!)) {
        final groups = (job['groups'] as String).split(',');
        (planned[job['platform'] as String] ??= []).addAll(groups);
      }

      expect(planned.keys, _allPlatforms);
      expect(planned.values, everyElement(unorderedEquals(flowGroups.keys)));
    });

    test('leave the matrix empty when no group is affected', () {
      expect(integration({'app/integration_test/app_test.dart'}), {
        'flows': 'false',
        'flow-matrix': '[]',
        'arm64': 'false',
      });
    });

    test('are the union over platforms in group order', () {
      final plan = _plan({
        'app/lib/ui/settings/settings_screen.dart',
        budgetsScreen,
      }, repository: repository());

      expect(plan.flows.selected.toList(), [
        'entries',
        'budgets',
        'preferences',
      ]);
    });

    test('are listed in the summary with their first reason', () {
      final summary = _plan({
        budgetsScreen,
        'app/lib/ui/budgets/budgets_header.dart',
      }, repository: repository()).summary(Workflow.integration);

      expect(
        summary,
        contains(
          '- `budgets` flows: `app/lib/ui/budgets/budgets_header.dart` is in '
          'a feature this group covers.\n',
        ),
      );
      expect('flows: '.allMatches(summary), hasLength(2));
    });

    test('name the rule that runs the core group', () {
      final summary = _plan({
        'app/ios/Runner/file',
      }).summary(Workflow.integration);

      expect(
        summary,
        contains(
          '- `core` flows: `app/ios/Runner/file` runs the core group: '
          'the ios runner folder.',
        ),
      );
    });

    test('say there was no base', () {
      expect(
        _plan(null).summary(Workflow.integration),
        contains('- `core` flows: no base to compare with'),
      );
    });

    test('are not looked up for other workflows', () {
      final repository = _repository()
        ..remove('app/integration_test/support/flow_app.dart');
      final plan = _plan({'app/lib/screen.dart'}, repository: repository);

      expect(plan.summary(Workflow.quality), isNot(contains('flows:')));
      expect(() => plan.outputs(Workflow.integration), throwsStateError);
    });
  });

  test('the summary states why and what was selected', () {
    final summary = _plan({'app/lib/screen.dart'}).summary(Workflow.quality);

    expect(summary, contains('- `app/lib/screen.dart`: Dart source'));
    expect(summary, contains('- `app-tests`: `true`'));
  });

  group('command line', () {
    test('selects from the changes since the base', () async {
      final repo = await _committedRepository();
      File('${repo.path}/app/lib/gone.dart').deleteSync();
      writeFile(repo, 'app/lib/screen.dart', 'const a = 1;');
      await git(repo, ['commit', '-qam', 'change']);

      final result = await runCli(cli, repo, [
        '--workflow',
        'quality',
        '--base',
        'HEAD~1',
        '--summary',
        'summary.md',
      ]);

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        _parsedOutputs(result)['app-shards'],
        contains('test/gone_test.dart test/screen_test.dart'),
      );
      expect(
        File('${repo.path}/summary.md').readAsStringSync(),
        contains('app/lib/gone.dart'),
      );
    });

    test('selects everything without a base', () async {
      final repo = await _committedRepository();

      final result = await runCli(cli, repo, ['--workflow', 'security']);

      expect(result.stdout, 'lockfile-integrity=true\n');
    });

    test('appends to an existing summary', () async {
      final repo = await _committedRepository();
      writeFile(repo, 'summary.md', 'earlier\n');

      await runCli(cli, repo, [
        '--workflow',
        'security',
        '--summary',
        'summary.md',
      ]);

      final summary = File('${repo.path}/summary.md').readAsStringSync();
      expect(summary, startsWith('earlier\n### CI plan: security'));
    });

    test('fails when git fails', () async {
      final repo = await _committedRepository();

      final result = await runCli(cli, repo, [
        '--workflow',
        'quality',
        '--base',
        'no-such-ref',
      ]);

      expect(result.exitCode, gitFailureExitCode);
      expect(result.stdout, isEmpty);
      expect(result.stderr, contains('no-such-ref'));
    });

    test('fails outside the repository root', () async {
      final empty = temporaryDirectory('ci_plan_empty');

      final result = await runCli(cli, empty, ['--workflow', 'quality']);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('no packages found'));
    });

    for (final arguments in [
      <String>[],
      ['--workflow'],
      ['--workflow', 'release'],
      ['--workflow', 'quality', '--base', ''],
      ['--workflow', 'quality', '--verbose', 'x'],
    ]) {
      test('rejects $arguments', () async {
        final repo = temporaryDirectory('ci_plan_usage');

        final result = await runCli(cli, repo, arguments);

        expect(result.exitCode, 2);
        expect(result.stderr, contains('usage:'));
      });
    }
  });
}

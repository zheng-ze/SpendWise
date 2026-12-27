import 'dart:io';

import 'package:test/test.dart';

import '../ci_plan.dart';
import '../git_changed.dart';
import '../repo_packages.dart';
import '../test_changed.dart';

import 'support/memory_files.dart';
import 'support/temp_repo.dart';

const _packages = [
  RepoPackage(path: 'packages/domain', name: 'domain'),
  RepoPackage(path: 'packages/analysis', name: 'analysis'),
  RepoPackage(path: 'packages/spendwise_lints', name: 'spendwise_lints'),
  RepoPackage(path: 'packages/ocr', name: 'ocr'),
  RepoPackage(path: 'app', name: 'spendwise'),
  RepoPackage(path: 'tool', name: 'spendwise_tool'),
];
const Map<String, String> _files = {
  'packages/domain/lib/money.dart': '',
  'packages/domain/test/money_test.dart': "import 'package:domain/money.dart';",
  'packages/analysis/test/summary_test.dart': '',
  'packages/ocr/test/ocr_test.dart': '',
  'app/lib/screen.dart': '',
  'app/test/screen_test.dart': "import '../lib/screen.dart';",
};

List<Suite> _suites(Set<String>? changed) => suitesFor(
  planFor(
    changed: changed,
    packages: _packages,
    files: const MemoryFiles(_files),
  ),
);

List<String> _commands(List<Suite> suites) => [
  for (final suite in suites)
    [suite.folder, suite.executable, ...suite.files].join(' '),
];

Future<Directory> _repository() async {
  final repo = await indexedRepo('test_changed', {
    'tool/packages.txt': 'app\n',
    'app/pubspec.yaml': 'name: spendwise\n',
    'docs/a.md': '',
  });
  await git(repo, ['commit', '-qm', 'base']);
  return repo;
}

void main() {
  final cli = File('test_changed.dart').absolute.path;

  group('suitesFor', () {
    test('runs every suite without a change set', () {
      expect(_commands(_suites(null)), [
        'packages/domain dart test/money_test.dart',
        'packages/analysis dart test/summary_test.dart',
        'packages/ocr flutter test/ocr_test.dart',
        'app flutter test/screen_test.dart',
        'tool dart',
        'packages/spendwise_lints dart',
      ]);
    });

    test('runs the tests that reach a changed file', () {
      expect(_commands(_suites({'app/lib/screen.dart'})), [
        'app flutter test/screen_test.dart',
        'tool dart',
      ]);
    });

    test('runs a whole package when its library selects no test', () {
      expect(_commands(_suites({'packages/analysis/lib/new.dart'})), [
        'packages/analysis dart',
        'tool dart',
      ]);
    });

    test('runs nothing for documentation', () {
      expect(_suites({'docs/a.md'}), isEmpty);
    });
  });

  group('runSuites', () {
    const suites = [
      Suite('a', 'dart'),
      Suite('b', 'dart'),
      Suite('c', 'flutter', ['test/c_test.dart']),
    ];

    late StringBuffer out;
    late StringBuffer errors;

    setUp(() {
      out = StringBuffer();
      errors = StringBuffer();
    });

    Future<int> runAll(SuiteRunner run) =>
        runSuites(suites, run, out: out, errors: errors);

    test('runs every suite after a failure and names it', () async {
      final ran = <String>[];

      final code = await runAll((suite) async {
        ran.add(suite.folder);
        return suite.folder == 'a' ? 1 : 0;
      });

      expect(code, 1);
      expect(ran, ['a', 'b', 'c']);
      expect('$errors', contains('failed in a'));
    });

    test('passes when every suite passes', () async {
      expect(await runAll((_) async => 0), 0);
      expect('$errors', isEmpty);
    });

    test('prints what was selected', () async {
      await runAll((_) async => 0);

      expect('$out', contains('c: flutter test, 1 test files'));
      expect('$out', contains('test/c_test.dart'));
    });

    test('passes the files after the test command', () {
      expect(suites.last.arguments, [
        'test',
        '--test-randomize-ordering-seed=random',
        'test/c_test.dart',
      ]);
    });

    test('runs a suite in its folder', () async {
      final folder = temporaryDirectory('test_changed_suite').path;

      final code = await runProcess(Suite(folder, 'true'));

      expect(code, 0);
    });
  });

  group('the CLI', () {
    for (final arguments in [
      <String>[],
      ['--base'],
      ['--base', ''],
      ['--staged', '--all'],
      ['--verbose'],
    ]) {
      test('rejects $arguments', () async {
        final repo = temporaryDirectory('test_changed_usage');

        final result = await runCli(cli, repo, arguments);

        expect(result.exitCode, 2);
        expect(result.stderr, contains('usage:'));
      });
    }

    test('says when nothing is selected', () async {
      final repo = await _repository();
      writeFile(repo, 'docs/a.md', 'changed');
      await git(repo, ['add', '-A']);

      final result = await runCli(cli, repo, ['--staged']);

      expect(result.exitCode, 0);
      expect(result.stdout, contains('no tests selected'));
    });

    test('fails when git fails', () async {
      final repo = await _repository();

      final result = await runCli(cli, repo, ['--base', 'no-such-ref']);

      expect(result.exitCode, gitFailureExitCode);
      expect(result.stderr, contains('no-such-ref'));
    });
  });
}

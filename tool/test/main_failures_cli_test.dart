import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../dart_imports.dart';
import '../git_changed.dart';
import '../repo_packages.dart';

import 'support/repository_files.dart';
import 'support/temp_repo.dart';

const _fakeGh = r'''
#!/usr/bin/env bash
echo "$*" >> "$FAKE_GH/calls"
if [ -f "$FAKE_GH/fail" ] && [[ "$*" == *"$(cat "$FAKE_GH/fail")"* ]]; then
  echo 'HTTP 403' >&2
  exit 1
fi
case "$*" in
  *commits/*/pulls) cat "$FAKE_GH/pulls.json" ;;
  *--slurp*) cat "$FAKE_GH/comments.json" ;;
  *)
    while [ "$#" -gt 1 ]; do
      if [ "$1" = --input ]; then cp "$2" "$FAKE_GH/sent.json"; fi
      shift
    done
    echo '{}'
    ;;
esac
''';
const _mergedPulls =
    '[{"number":7,"merged_at":"2026-01-01T00:00:00Z",'
    '"merge_commit_sha":"abc","base":{"ref":"main"}}]';
const _ownBody = '''
<!-- main-failures -->
<!-- main-failures:integration -->
kept
<!-- /main-failures:integration -->
''';
final String _ownPages = jsonEncode([
  [
    {
      'id': 11,
      'user': {'login': 'github-actions[bot]'},
      'body': _ownBody,
    },
  ],
]);
const _commentFlags = [
  '--sha',
  'abc',
  '--repository',
  'o/r',
  '--run-url',
  'https://example.invalid/run/1',
];

String _failing(String file) => [
  '{"suite":{"id":0,"path":"$file"},"type":"suite"}',
  '{"test":{"id":1,"suiteID":0},"type":"testStart"}',
  '{"testID":1,"result":"failure","type":"testDone"}',
  '{"success":false,"type":"done"}',
].join('\n');

Future<Directory> _repository() async {
  final repo = await indexedRepo('main_failures', {
    'tool/packages.txt': 'app\n',
    'app/pubspec.yaml': 'name: spendwise\n',
    'app/lib/screen.dart': '',
    'app/test/screen_test.dart': "import '../lib/screen.dart';",
    'app/test/other_test.dart': '',
  });
  await git(repo, ['commit', '-qm', 'base']);
  writeFile(repo, 'app/lib/screen.dart', 'const a = 1;');
  await git(repo, ['commit', '-qam', 'change']);
  return repo;
}

void main() {
  final cli = File('main_failures.dart').absolute.path;

  late Directory repo;
  late Directory gh;

  setUp(() async {
    repo = await _repository();
    gh = temporaryDirectory('main_failures_gh');
    writeFiles(gh, {
      'gh': _fakeGh,
      'pulls.json': _mergedPulls,
      'comments.json': '[[]]',
    });
    Process.runSync('chmod', ['+x', '${gh.path}/gh']);
  });

  void result(String job, String file) =>
      writeFile(repo, 'results/results-$job.1.json', _failing(file));

  Future<ProcessResult> run({
    String workflow = 'quality',
    String base = 'HEAD~1',
    List<String> flags = _commentFlags,
  }) => runCli(
    cli,
    repo,
    [
      '--workflow',
      workflow,
      '--base',
      base,
      '--results',
      'results',
      '--summary',
      'summary.md',
      '--attempt',
      '1',
      ...flags,
    ],
    environment: {
      'PATH': '${gh.path}:${Platform.environment['PATH']}',
      'FAKE_GH': gh.path,
    },
  );

  String? ghFile(String name) {
    final file = File('${gh.path}/$name');
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  String summary() => File('${repo.path}/summary.md').readAsStringSync();

  String sentBody() =>
      (jsonDecode(ghFile('sent.json')!) as Map<String, Object?>)['body']!
          as String;

  test('comments on the merged pull request about a skipped test', () async {
    result('app-0', 'test/other_test.dart');

    final outcome = await run();

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(summary(), contains('(1 failed test): skipped on the PR'));
    expect(summary(), contains('Did not finish: `domain`'));
    expect(ghFile('calls'), contains('api repos/o/r/commits/abc/pulls'));
    expect(ghFile('calls'), contains('--method POST repos/o/r/issues/7/'));
    expect(sentBody(), contains('`app/test/other_test.dart`'));
  });

  test('updates its own comment and keeps the other section', () async {
    writeFile(gh, 'comments.json', _ownPages);
    result('app-0', 'test/other_test.dart');

    final outcome = await run();

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(ghFile('calls'), contains('PATCH repos/o/r/issues/comments/11'));
    expect(sentBody(), contains('\nkept\n'));
    expect(sentBody(), contains('<!-- main-failures:quality -->'));
  });

  test('does not call gh when the PR ran every failing test', () async {
    result('app-0', 'test/screen_test.dart');

    final outcome = await run();

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(summary(), contains(': ran on the PR'));
    expect(ghFile('calls'), isNull);
  });

  test('says when no pull request was merged', () async {
    writeFile(gh, 'pulls.json', '[]');
    result('app-0', 'test/other_test.dart');

    final outcome = await run();

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(summary(), contains('No merged pull request was found'));
    expect(ghFile('sent.json'), isNull);
  });

  test('keeps the summary when the comment fails', () async {
    writeFile(gh, 'fail', 'POST');
    result('app-0', 'test/other_test.dart');

    final outcome = await run();

    expect(outcome.exitCode, 1);
    expect(outcome.stderr, contains('HTTP 403'));
    expect(summary(), contains('skipped on the PR'));
  });

  test('reports a flow without the comment flags or results', () async {
    writeFile(
      repo,
      'results/results-android-1.1.json',
      '{"groups":{"entries":["adds"]},"passed":[]}',
    );

    final outcome = await run(
      workflow: 'integration',
      base: 'HEAD',
      flags: const [],
    );

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(summary(), contains('flow `adds` on android: skipped on the PR'));
    expect(summary(), contains('`ios-1`'));
    expect(ghFile('calls'), isNull);
  });

  test('lists every job when there is no results folder', () async {
    final outcome = await run();

    expect(outcome.exitCode, 0, reason: '${outcome.stderr}');
    expect(summary(), contains('`app-0`'));
  });

  test('fails when git cannot reach the base', () async {
    final outcome = await run(base: 'no-such-ref');

    expect(outcome.exitCode, gitFailureExitCode);
    expect(outcome.stderr, contains('no-such-ref'));
  });

  for (final (name, workflow, flags) in [
    ('a workflow without results', 'security', <String>[]),
    ('part of the comment flags', 'quality', ['--sha', 'abc']),
    ('an unknown flag', 'quality', ['--verbose', 'yes']),
  ]) {
    test('prints the usage for $name', () async {
      final outcome = await run(workflow: workflow, flags: flags);

      expect(outcome.exitCode, 2);
      expect(outcome.stderr, contains('usage:'));
    });
  }

  test('prints the usage for a missing flag', () async {
    final outcome = await runCli(cli, repo, ['--workflow', 'quality']);

    expect(outcome.exitCode, 2);
    expect(outcome.stderr, contains('Missing --base'));
  });

  test('needs no package, because its job runs no pub get', () {
    const files = RepositoryFiles();
    final closure = importClosure(
      ['tool/main_failures.dart'],
      repoPackages(files.read),
      files,
    );
    final uris = [
      for (final path in closure)
        for (final directive in importUris(files.read(path)!)) directive.uri,
    ];

    expect(closure, contains('tool/ci_plan.dart'));
    expect(closure, everyElement(startsWith('tool/')));
    expect(uris, everyElement(isNot(startsWith(packagePrefix))));
  });
}

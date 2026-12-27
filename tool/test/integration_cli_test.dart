import 'dart:io';

import 'package:test/test.dart';

import '../git_changed.dart';

import 'support/temp_repo.dart';

Future<Directory> _repository() async {
  final repo = await indexedRepo('integration', {
    'tool/packages.txt': 'app\n',
    'app/pubspec.yaml': 'name: spendwise\n',
    'docs/a.md': '',
  });
  await git(repo, ['commit', '-qm', 'base']);
  writeFile(repo, 'docs/a.md', 'changed');
  await git(repo, ['commit', '-qam', 'change']);
  return repo;
}

void main() {
  final cli = File('integration.dart').absolute.path;

  Future<ProcessResult> since(Directory repo, String base) =>
      runCli(cli, repo, ['--base', base]);

  test('says when no group is affected and runs nothing', () async {
    final repo = await _repository();

    final result = await since(repo, 'HEAD~1');

    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, 'No flow group is affected since HEAD~1.\n');
  });

  test('fails when git fails', () async {
    final repo = await _repository();

    final result = await since(repo, 'no-such-ref');

    expect(result.exitCode, gitFailureExitCode);
    expect(result.stderr, contains('no-such-ref'));
  });

  test('fails outside the repository root', () async {
    final empty = temporaryDirectory('integration_empty');

    final result = await since(empty, 'HEAD');

    expect(result.exitCode, 1);
    expect(result.stderr, contains('No packages found'));
  });

  test('prints the usage for conflicting arguments', () async {
    final repo = temporaryDirectory('integration_usage');

    final result = await runCli(cli, repo, [
      '--base',
      'HEAD',
      '--flow',
      'plans',
    ]);

    expect(result.exitCode, 64);
    expect(result.stderr, contains('usage:'));
  });
}

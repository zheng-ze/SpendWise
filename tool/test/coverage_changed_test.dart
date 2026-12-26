import 'dart:io';

import 'package:test/test.dart';

import 'support/temp_repo.dart';

final String _cli = File('coverage_changed.dart').absolute.path;

const _package = 'packages/domain';
const _source = 'lib/x.dart';
const _editedSource = 'int twice(int x) => x * 2;\n';
const _fullLines = ['DA:1,1'];

Future<Directory> _repoEditing(String path, String source) async {
  final repo = temporaryDirectory('coverage_changed');
  await git(repo, ['init', '-q', '-b', 'main']);
  await git(repo, ['commit', '-qm', 'base', '--allow-empty']);
  await git(repo, ['switch', '-q', '-c', 'feature']);
  writeFile(repo, '$_package/$path', source);
  await git(repo, ['add', '-A']);
  await git(repo, ['commit', '-qm', 'change']);
  return repo;
}

Future<ProcessResult> _check(
  List<String> records, {
  String path = _source,
  String source = _editedSource,
  bool branches = true,
}) async {
  final repo = await _repoEditing(path, source);
  writeFile(repo, 'lcov.info', records.join('\n'));
  final result = await runCli(_cli, repo, [
    '--package',
    _package,
    '--base',
    'main',
    '--lcov',
    'lcov.info',
    '--min',
    '100',
    if (branches) ...['--min-branch', '100'],
  ]);
  return result;
}

void main() {
  test('passes when every line and branch is hit', () async {
    final result = await _check([
      'SF:/repo/$_package/$_source',
      ..._fullLines,
      'BRDA:1,0,0,1',
    ]);

    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('names the uncovered lines of a line shortfall', () async {
    final result = await _check([
      'SF:$_source',
      'DA:9,0',
      'DA:2,0',
      'DA:1,1',
      'DA:3,1',
    ], branches: false);

    expect(result.exitCode, 1);
    expect(
      result.stderr,
      contains(
        '$_package/$_source: 50.0% line coverage, needs 100.0%; '
        'uncovered at lines 2, 9',
      ),
    );
  });

  test('names the uncovered lines of a branch shortfall', () async {
    final result = await _check([
      'SF:$_source',
      ..._fullLines,
      'BRDA:46,0,0,-',
      'BRDA:39,0,0,0',
      'BRDA:1,0,0,1',
    ]);

    expect(result.exitCode, 1);
    expect(
      result.stderr,
      contains(
        '$_package/$_source: 33.3% branch coverage, needs 100.0%; '
        'uncovered at lines 39, 46',
      ),
    );
  });

  test('ignores branches when no branch minimum is given', () async {
    final result = await _check([
      'SF:$_source',
      ..._fullLines,
      'BRDA:1,0,0,0',
    ], branches: false);

    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('passes a file without branches', () async {
    final result = await _check([
      'SF:$_source',
      ..._fullLines,
      'SF:lib/other.dart',
      'BRDA:1,0,0,1',
    ]);

    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('fails a report collected without branch coverage', () async {
    final result = await _check(['SF:$_source', ..._fullLines]);

    expect(result.exitCode, 1);
    expect(result.stderr, contains('has no BRDA record'));
  });

  test('passes an empty report when no library file was edited', () async {
    final result = await _check([], path: 'test/x_test.dart');

    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('fails an empty report when a library file was edited', () async {
    final result = await _check([]);

    expect(result.exitCode, 1);
  });

  test('fails an edited file that no test loads', () async {
    final result = await _check(['SF:lib/other.dart', 'BRDA:1,0,0,1']);

    expect(result.exitCode, 1);
    expect(result.stderr, contains('$_package/$_source: no coverage data'));
  });

  test('passes an unloaded file that declares no executable code', () async {
    final result = await _check([
      'SF:lib/other.dart',
      'BRDA:1,0,0,1',
    ], source: 'typedef Handler = void Function(int value);\n');

    expect(result.exitCode, 0, reason: '${result.stderr}');
  });
}

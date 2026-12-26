import 'dart:io';

import 'package:test/test.dart';

import '../findings.dart';

import 'support/compiled_cli.dart';
import 'support/temp_repo.dart';

final String _cli = compileConventions();

const _directory = 'docs/knowledge';
const _indexPath = '$_directory/INDEX.md';
const _entryPath = '$_directory/budgets.md';
const _listPath = '.greptile/files.md';
const _marker = 'Last reconciled: 2026-01-02';

String _entry(String marker) => '# Budgets\n\n$marker\n';

String _index(String body) => '# Index\n\n$_marker\n\n$body\n';

String _list(List<String> paths) => [
  '{"files": [',
  for (final path in paths) '  {"path": "$path"},',
  ']}',
  '',
].join('\n');

Map<String, String> _cleanRepo() => {
  _indexPath: _index('[budgets.md](budgets.md)'),
  _entryPath: _entry(_marker),
  _listPath: _list([_indexPath, _entryPath, 'docs/DOMAIN.md']),
};

Future<Directory> _repo(Map<String, String> changes) async {
  final repo = temporaryDirectory('knowledge');
  writeFiles(repo, {..._cleanRepo(), ...changes});
  await git(repo, ['init', '-q']);
  await git(repo, ['add', '-A']);
  return repo;
}

Future<Directory> _committed(Map<String, String> changes) async {
  final repo = await _repo(changes);
  await git(repo, ['commit', '-qm', 'test: base']);
  return repo;
}

Future<String> _run(Directory repo, List<String> mode) async {
  final result = await runCli(_cli, repo, [...mode, '--group', hygieneGroup]);
  return '${result.stderr}';
}

Future<String> _findings(Map<String, String> changes) async {
  final repo = await _repo(changes);
  final found = await _run(repo, ['--all']);
  return found;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  test('a consistent knowledge base reports nothing', () async {
    expect(await _findings({}), isEmpty);
  });

  test('HYG-16 accepts a commit SHA marker', () async {
    final found = await _findings({
      _entryPath: _entry('Last reconciled: 2f06d769'),
    });

    expect(found, isEmpty);
  });

  test('HYG-16 reports a missing marker at the first line', () async {
    final found = await _findings({_entryPath: '# Budgets\n'});

    expect(found, contains('$_entryPath:1: [HYG-16]'));
  });

  test('HYG-16 reports a malformed marker at its line', () async {
    final found = await _findings({
      _entryPath: _entry('Last reconciled: yesterday'),
    });

    expect(found, contains('$_entryPath:3: [HYG-16]'));
  });

  test('HYG-16 covers the index', () async {
    final found = await _findings({_indexPath: 'budgets.md\n'});

    expect(found, contains('$_indexPath:1: [HYG-16]'));
  });

  test('HYG-17 names every unlisted entry, the index included', () async {
    final found = await _findings({_listPath: _list([])});

    expect(found, contains('$_listPath:1: [HYG-17]'));
    expect(found, contains('(missing $_indexPath)'));
    expect(found, contains('(missing $_entryPath)'));
  });

  test('HYG-17 reports a listed file that is no entry at its line', () async {
    final found = await _findings({
      _listPath: _list([_indexPath, _entryPath, '$_directory/gone.md']),
    });

    expect(found, contains('$_listPath:4: [HYG-17]'));
    expect(found, isNot(contains('missing')));
  });

  test('HYG-17 reports every entry without a file list', () async {
    final repo = await _repo({});
    File('${repo.path}/$_listPath').deleteSync();

    final found = await _run(repo, ['--all']);

    expect(found, contains('(missing $_entryPath)'));
  });

  test('HYG-18 names the entry that the index leaves out', () async {
    final found = await _findings({_indexPath: _index('no links')});

    expect(found, contains('$_indexPath:1: [HYG-18]'));
    expect(found, contains('(missing budgets.md)'));
    expect(found, isNot(contains('(missing INDEX.md)')));
  });

  test('HYG-18 reports every entry without an index', () async {
    final repo = await _repo({});
    File('${repo.path}/$_indexPath').deleteSync();

    final found = await _run(repo, ['--all']);

    expect(found, contains('(missing budgets.md)'));
  });

  test('only Markdown files directly in the directory are entries', () async {
    final found = await _findings({
      '$_directory/notes.txt': 'x\n',
      '$_directory/drafts/a.md': 'x\n',
    });

    expect(found, isEmpty);
  });

  test('an unrelated edit leaves old knowledge problems alone', () async {
    final repo = await _committed({_entryPath: '# Budgets\n'});
    writeFiles(repo, {'note.txt': 'x\n'});
    await git(repo, ['add', '-A']);

    expect(await _run(repo, ['--staged']), isEmpty);
  });

  test('editing the file list checks the whole knowledge base', () async {
    final repo = await _committed({_entryPath: '# Budgets\n'});
    writeFiles(repo, {
      _listPath: _list([_indexPath, _entryPath]),
    });
    await git(repo, ['add', '-A']);

    final staged = await _run(repo, ['--staged']);
    await git(repo, ['commit', '-qm', 'test: next']);
    final based = await _run(repo, ['--base', 'HEAD~1']);

    for (final found in [staged, based]) {
      expect(found, contains('$_entryPath:1: [HYG-16]'));
    }
  });

  test('deleting an entry reports its stale listing', () async {
    final repo = await _committed({});
    await git(repo, ['rm', '-q', _entryPath]);

    final staged = await _run(repo, ['--staged']);
    await git(repo, ['commit', '-qm', 'test: delete']);
    final based = await _run(repo, ['--base', 'HEAD~1']);

    for (final found in [staged, based]) {
      expect(found, contains('$_listPath:3: [HYG-17]'));
    }
  });

  test('--staged reads the staged content, not the working tree', () async {
    final repo = await _committed({});
    writeFiles(repo, {_entryPath: '# Budgets\n'});
    await git(repo, ['add', '-A']);
    writeFiles(repo, {_entryPath: _entry(_marker)});

    final found = await _run(repo, ['--staged']);

    expect(found, contains('$_entryPath:1: [HYG-16]'));
  });
}

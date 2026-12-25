import 'dart:io';

import 'package:test/test.dart';

import '../lint_config_rules.dart';

import 'support/compiled_cli.dart';

final String _cli = compileConventions();

const _mainBranch = 'main';
const _sourcePath = 'app/lib/sample.dart';
const _otherPath = 'app/lib/other.dart';
const _pubspecPath = 'app/pubspec.yaml';
const _rootPath = 'analysis_options.yaml';
const _snapshotPath = 'app/drift_schemas/drift_schema_v1.json';
const _nextSnapshotPath = 'app/drift_schemas/drift_schema_v2.json';
const _cleanSource = 'const a = 1;\n';
const _violatingSource = 'final a = b.toUtc();\n';
const _cleanPubspec = 'name: spendwise\n';
const _sourceImport = "import 'package:spendwise/sample.dart';\n";
const _otherImport = "import 'package:spendwise/other.dart';\n";
const _edited = '{"edited": true}\n';

Future<void> _git(Directory repo, List<String> arguments) async {
  final result = await Process.run('git', [
    '-c',
    'user.name=t',
    '-c',
    'user.email=t@example.invalid',
    '-c',
    'commit.gpgsign=false',
    '-c',
    'core.hooksPath=/dev/null',
    ...arguments,
  ], workingDirectory: repo.path);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
}

void _write(Directory repo, String path, String content) {
  final file = File('${repo.path}/$path');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

Future<void> _stage(Directory repo, Map<String, String> files) async {
  for (final entry in files.entries) {
    _write(repo, entry.key, entry.value);
  }
  await _git(repo, ['add', '-A']);
}

Future<void> _commit(Directory repo, Map<String, String> files) async {
  await _stage(repo, files);
  await _git(repo, ['commit', '-qm', 'test: change']);
}

Future<Directory> _repo() async {
  final repo = Directory.systemTemp.createTempSync('staged_checks');
  addTearDown(() => repo.deleteSync(recursive: true));
  await _git(repo, ['init', '-q', '-b', _mainBranch]);
  await _commit(repo, {
    'tool/packages.txt': 'app flutter\n',
    _pubspecPath: _cleanPubspec,
    _snapshotPath: '{}\n',
  });
  return repo;
}

Future<String> _staged(Directory repo) async {
  final result = await Process.run('dart', [
    _cli,
    '--staged',
  ], workingDirectory: repo.path);
  return '${result.stderr}';
}

Future<void> _markReleased(Directory repo) =>
    _git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);

Future<Directory> _featureWithNewSnapshot() async {
  final repo = await _repo();
  await _markReleased(repo);
  await _git(repo, ['switch', '-q', '-c', 'feature']);
  await _commit(repo, {_nextSnapshotPath: '{}\n'});
  return repo;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  group('--staged reads the index', () {
    test('a staged violation hidden by the disk copy is reported', () async {
      final repo = await _repo();
      await _stage(repo, {_sourcePath: _violatingSource});
      _write(repo, _sourcePath, _cleanSource);

      expect(await _staged(repo), contains('$_sourcePath:1: [DATE-1]'));
    });

    test('a staged file missing from disk is checked', () async {
      final repo = await _repo();
      await _stage(repo, {_sourcePath: _violatingSource});
      File('${repo.path}/$_sourcePath').deleteSync();

      expect(await _staged(repo), contains('$_sourcePath:1: [DATE-1]'));
    });

    test('an unstaged violation is not reported', () async {
      final repo = await _repo();
      await _stage(repo, {_sourcePath: _cleanSource});
      _write(repo, _sourcePath, _violatingSource);

      expect(await _staged(repo), isEmpty);
    });

    test('pubspec rules read the staged pubspec', () async {
      final repo = await _repo();
      await _stage(repo, {
        _pubspecPath: '${_cleanPubspec}dependencies:\n  mockito: ^5.0.0\n',
      });
      _write(repo, _pubspecPath, _cleanPubspec);

      expect(await _staged(repo), contains('$_pubspecPath:3: [BOUND-9]'));
    });

    test('lint config rules read the staged options', () async {
      final repo = await _repo();
      await _stage(repo, {_rootPath: 'linter:\n  rules: {}\n'});
      File('${repo.path}/$_rootPath').deleteSync();

      expect(await _staged(repo), contains('[LINT-3]'));
      expect(requiredLints, isNotEmpty);
    });

    test('graph rules read the staged imports', () async {
      final repo = await _repo();
      await _stage(repo, {
        _sourcePath: _otherImport,
        _otherPath: _sourceImport,
      });
      _write(repo, _sourcePath, _cleanSource);
      File('${repo.path}/$_otherPath').deleteSync();

      final found = await _staged(repo);

      expect(found, contains('$_sourcePath:1: [BOUND-8]'));
      expect(found, contains('$_otherPath:1: [BOUND-8]'));
    });
  });

  group('DATA-6 with --staged', () {
    test('allows editing a snapshot added on the branch', () async {
      final repo = await _featureWithNewSnapshot();
      await _stage(repo, {_nextSnapshotPath: _edited});

      expect(await _staged(repo), isEmpty);
    });

    test('rejects editing a released snapshot', () async {
      final repo = await _featureWithNewSnapshot();
      await _stage(repo, {_snapshotPath: _edited});

      expect(await _staged(repo), contains('$_snapshotPath: [DATA-6]'));
    });

    test('compares with HEAD without origin/main', () async {
      final repo = await _repo();
      await _stage(repo, {_snapshotPath: _edited});

      expect(await _staged(repo), contains('$_snapshotPath: [DATA-6]'));
    });

    test('rejects editing a snapshot that a merge brings in', () async {
      final repo = await _repo();
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      await _commit(repo, {'note.txt': 'x\n'});
      await _git(repo, ['switch', '-q', _mainBranch]);
      await _commit(repo, {_nextSnapshotPath: '{}\n'});
      await _markReleased(repo);
      await _git(repo, ['switch', '-q', 'feature']);
      await _git(repo, ['merge', '-q', '--no-commit', '--no-ff', _mainBranch]);
      await _stage(repo, {_nextSnapshotPath: _edited});

      expect(await _staged(repo), contains('$_nextSnapshotPath: [DATA-6]'));
    });
  });
}

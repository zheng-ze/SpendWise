import 'dart:io';

import 'package:test/test.dart';

import '../lint_config_rules.dart';

import 'support/compiled_cli.dart';
import 'support/temp_repo.dart';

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

Future<void> _stage(Directory repo, Map<String, String> files) async {
  for (final entry in files.entries) {
    writeFile(repo, entry.key, entry.value);
  }
  await git(repo, ['add', '-A']);
}

Future<void> _commit(Directory repo, Map<String, String> files) async {
  await _stage(repo, files);
  await git(repo, ['commit', '-qm', 'test: change']);
}

Future<Directory> _repo() async {
  final repo = temporaryDirectory('staged_checks');
  await git(repo, ['init', '-q', '-b', _mainBranch]);
  await _commit(repo, {
    'tool/packages.txt': 'app flutter\n',
    _pubspecPath: _cleanPubspec,
    _snapshotPath: '{}\n',
  });
  return repo;
}

Future<String> _staged(Directory repo) async {
  final result = await runCli(_cli, repo, ['--staged']);
  return '${result.stderr}';
}

Future<void> _markReleased(Directory repo) =>
    git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);

Future<Directory> _featureWithNewSnapshot() async {
  final repo = await _repo();
  await _markReleased(repo);
  await git(repo, ['switch', '-q', '-c', 'feature']);
  await _commit(repo, {_nextSnapshotPath: '{}\n'});
  return repo;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  group('--staged reads the index', () {
    test('a staged violation hidden by the disk copy is reported', () async {
      final repo = await _repo();
      await _stage(repo, {_sourcePath: _violatingSource});
      writeFile(repo, _sourcePath, _cleanSource);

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
      writeFile(repo, _sourcePath, _violatingSource);

      expect(await _staged(repo), isEmpty);
    });

    test('pubspec rules read the staged pubspec', () async {
      final repo = await _repo();
      await _stage(repo, {
        _pubspecPath: '${_cleanPubspec}dependencies:\n  mockito: ^5.0.0\n',
      });
      writeFile(repo, _pubspecPath, _cleanPubspec);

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
      writeFile(repo, _sourcePath, _cleanSource);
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

      expect(await _staged(repo), contains('$_snapshotPath:1: [DATA-6]'));
    });

    test('compares with HEAD without origin/main', () async {
      final repo = await _repo();
      await _stage(repo, {_snapshotPath: _edited});

      expect(await _staged(repo), contains('$_snapshotPath:1: [DATA-6]'));
    });

    test('rejects editing a snapshot that a merge brings in', () async {
      final repo = await _repo();
      await git(repo, ['switch', '-q', '-c', 'feature']);
      await _commit(repo, {'note.txt': 'x\n'});
      await git(repo, ['switch', '-q', _mainBranch]);
      await _commit(repo, {_nextSnapshotPath: '{}\n'});
      await _markReleased(repo);
      await git(repo, ['switch', '-q', 'feature']);
      await git(repo, ['merge', '-q', '--no-commit', '--no-ff', _mainBranch]);
      await _stage(repo, {_nextSnapshotPath: _edited});

      expect(await _staged(repo), contains('$_nextSnapshotPath:1: [DATA-6]'));
    });
  });
}

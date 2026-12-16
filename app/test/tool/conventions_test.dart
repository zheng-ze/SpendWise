import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/convention_rules.dart';

const _fixtureDirectory = '../tool/convention_fixtures';
const _outOfScopePath = 'tool/sample.dart';
const _cliPath = 'tool/conventions.dart';
const _legacyPath = 'app/lib/legacy.dart';
const _editedPath = 'app/lib/edited.dart';
const _violatingLine = 'load().then((value) => use(value));\n';
const _cleanLine = 'final value = await load();\n';
const _mainBranch = 'main';

List<String> _fixture(String id, String kind) =>
    File('$_fixtureDirectory/$id.$kind.txt').readAsLinesSync();

Future<ProcessResult> _git(Directory repo, List<String> arguments) =>
    Process.run('git', arguments, workingDirectory: repo.path);

void _write(Directory repo, String path, String content) {
  final file = File('${repo.path}/$path');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

Future<Directory> _repoWithLegacyViolation() async {
  final repo = Directory.systemTemp.createTempSync('conventions_cli');
  await _git(repo, ['init', '-q', '-b', _mainBranch]);
  await _git(repo, ['config', 'user.email', 'test@example.com']);
  await _git(repo, ['config', 'user.name', 'Test']);
  await _git(repo, ['config', 'commit.gpgsign', 'false']);
  await _git(repo, [
    'config',
    'core.hooksPath',
    Platform.isWindows ? 'NUL' : '/dev/null',
  ]);
  _write(repo, _legacyPath, _violatingLine);
  _write(repo, _editedPath, _cleanLine);
  await _git(repo, ['add', '.']);
  await _git(repo, ['commit', '-q', '-m', 'legacy']);
  return repo;
}

Future<ProcessResult> _runCli(Directory repo, List<String> arguments) {
  final script = File('../$_cliPath').absolute.path;
  return Process.run('dart', [
    script,
    ...arguments,
  ], workingDirectory: repo.path);
}

void main() {
  group('convention rules', () {
    for (final rule in conventionRules) {
      test('${rule.id} fires on its violating sample', () {
        final lines = _fixture(rule.id, 'violating');
        final found = violationsIn(rule, rule.samplePath, lines);
        expect(found, isNotEmpty);
        expect(found.first.toString(), contains('[${rule.id}]'));
        expect(found.first.toString(), contains(rule.alternative));
      });

      test('${rule.id} stays silent on its allowed sample', () {
        final lines = _fixture(rule.id, 'allowed');
        expect(violationsIn(rule, rule.samplePath, lines), isEmpty);
      });

      test('${rule.id} ignores files outside its scope', () {
        final lines = _fixture(rule.id, 'violating');
        expect(violationsIn(rule, _outOfScopePath, lines), isEmpty);
      });

      test('${rule.id} ignores generated files', () {
        final lines = _fixture(rule.id, 'violating');
        final generated = rule.samplePath.replaceFirst('.dart', '.g.dart');
        expect(violationsIn(rule, generated, lines), isEmpty);
      });
    }

    test('rule ids are unique', () {
      final ids = conventionRules.map((rule) => rule.id);
      expect(ids.toSet(), hasLength(conventionRules.length));
    });

    test('every allowed line is exercised by its allowed fixture', () {
      final stale = conventionRules
          .expand((rule) => rule.allowedLines.map((line) => (rule, line)))
          .where((entry) {
            final text = _fixture(entry.$1.id, 'allowed').join('\n');
            return !text.contains(entry.$2);
          });
      expect(stale, isEmpty);
    });
  });

  group('conventions CLI', () {
    late Directory repo;

    setUp(() async => repo = await _repoWithLegacyViolation());
    tearDown(() => repo.deleteSync(recursive: true));

    test('--base reports an edited violating file, not a legacy one', () async {
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      _write(repo, _editedPath, _violatingLine);
      await _git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await _runCli(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_editedPath:1: [then-chain]'));
      expect(result.stderr, contains('use async/await'));
      expect(result.stderr, isNot(contains(_legacyPath)));
    });

    test(
      '--staged reports a staged violating file, not a legacy one',
      () async {
        _write(repo, _editedPath, _violatingLine);
        await _git(repo, ['add', _editedPath]);
        final result = await _runCli(repo, ['--staged']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains(_editedPath));
        expect(result.stderr, isNot(contains(_legacyPath)));
      },
    );

    test('--base passes when the edited files are clean', () async {
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      _write(repo, _editedPath, '$_cleanLine// edit\n');
      await _git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await _runCli(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 0);
    });

    test('--all reports the legacy file too', () async {
      final result = await _runCli(repo, ['--all']);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_legacyPath:1: [then-chain]'));
    });

    test('--group runs only that group', () async {
      final ui = await _runCli(repo, ['--all', '--group', 'ui']);
      final source = await _runCli(repo, ['--all', '--group', 'source']);
      expect(ui.exitCode, 0);
      expect(source.exitCode, 1);
    });

    test('an unknown group fails', () async {
      final result = await _runCli(repo, ['--all', '--group', 'nope']);
      expect(result.exitCode, 2);
    });

    test('no arguments print usage', () async {
      final result = await _runCli(repo, []);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('usage'));
    });

    test('--print-files lists the selected files', () async {
      final result = await _runCli(repo, ['--all', '--print-files']);
      expect(result.stdout, contains(_legacyPath));
      expect(result.stdout, contains(_editedPath));
    });

    test('explicit files are checked', () async {
      final result = await _runCli(repo, [_legacyPath]);
      expect(result.exitCode, 1);
    });
  });
}

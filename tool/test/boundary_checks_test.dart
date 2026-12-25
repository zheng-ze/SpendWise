import 'dart:io';

import 'package:test/test.dart';

import '../boundary_lines.dart';
import '../convention_rules.dart';
import '../pubspec_rules.dart';

import 'support/compiled_cli.dart';

final String _cli = compileConventions();

const _mainBranch = 'main';
const _packagesListing = 'tool/packages.txt';
const _domainPubspec = 'packages/domain/pubspec.yaml';
const _appPubspec = 'app/pubspec.yaml';
const _importerPath = 'app/lib/importer.dart';
const _importedPath = 'app/lib/imported.dart';
const _crossImport = "import 'package:spendwise/imported.dart';\n";
const _backImport = "import 'package:spendwise/importer.dart';\n";
const _cleanPubspec = 'name: domain\n';
const _appHeader = 'name: spendwise\n';
const _boundaries = ['--all', '--group', 'boundaries'];

ConventionRule _rule(String id) =>
    conventionRules.firstWhere((rule) => rule.id == id);

Future<ProcessResult> _git(Directory repo, List<String> arguments) =>
    Process.run('git', arguments, workingDirectory: repo.path);

void _write(Directory repo, String path, String content) {
  final file = File('${repo.path}/$path');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

Future<Directory> _repo(Map<String, String> files) async {
  final repo = Directory.systemTemp.createTempSync('boundary_checks');
  addTearDown(() => repo.deleteSync(recursive: true));
  await _git(repo, ['init', '-q', '-b', _mainBranch]);
  await _git(repo, ['config', 'user.email', 'test@example.com']);
  await _git(repo, ['config', 'user.name', 'Test']);
  await _git(repo, ['config', 'commit.gpgsign', 'false']);
  await _git(repo, ['config', 'core.hooksPath', '/dev/null']);
  _write(repo, _packagesListing, 'packages/domain dart\napp flutter\n');
  _write(repo, _domainPubspec, _cleanPubspec);
  _write(repo, _appPubspec, _appHeader);
  files.forEach((path, content) => _write(repo, path, content));
  await _git(repo, ['add', '.']);
  await _git(repo, ['commit', '-q', '-m', 'base']);
  return repo;
}

Future<ProcessResult> _run(Directory repo, List<String> arguments) {
  return Process.run('dart', [_cli, ...arguments], workingDirectory: repo.path);
}

Future<ProcessResult> _runOnFeature(
  Directory repo,
  Map<String, String> edits, {
  List<String> deletes = const [],
}) async {
  await _git(repo, ['switch', '-q', '-c', 'feature']);
  edits.forEach((path, content) => _write(repo, path, content));
  for (final path in deletes) {
    File('${repo.path}/$path').deleteSync();
  }
  await _git(repo, ['add', '-A']);
  await _git(repo, ['commit', '-q', '-m', 'change']);
  final result = await _run(repo, [
    '--base',
    _mainBranch,
    '--group',
    'boundaries',
  ]);
  return result;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  group('BOUND-3 per-layer patterns', () {
    final rule = _rule('BOUND-3');
    const app = "import 'package:spendwise/boot/providers.dart';";
    const analysis = "import 'package:analysis/analysis.dart';";
    const domain = "import 'package:domain/domain.dart';";
    const ocr = "import 'package:ocr/ocr.dart';";

    bool fires(String line, String root) =>
        rule.isViolation(line, path: '${root}sample.dart');

    test('domain imports none of analysis, ocr and app', () {
      const root = 'packages/domain/lib/';
      expect(
        [app, analysis, ocr].map((l) => fires(l, root)),
        everyElement(true),
      );
      expect(fires(domain, root), isFalse);
    });

    test('analysis imports domain only', () {
      const root = 'packages/analysis/lib/';
      expect([app, ocr].map((l) => fires(l, root)), everyElement(true));
      expect(
        [domain, analysis].map((l) => fires(l, root)),
        everyElement(false),
      );
    });

    test('ocr imports none of the other packages', () {
      const root = 'packages/ocr/lib/';
      expect(
        [app, domain, analysis].map((l) => fires(l, root)),
        everyElement(true),
      );
      expect(fires(ocr, root), isFalse);
    });
  });

  group('mixedDesignSystemLines', () {
    const material = "import 'package:material_ui/material_ui.dart';";
    const cupertino = "import 'package:cupertino_ui/cupertino_ui.dart';";

    test('reports the later import when both appear', () {
      expect(mixedDesignSystemLines([material, '', cupertino]), [3]);
      expect(mixedDesignSystemLines([cupertino, material]), [2]);
    });

    test('reports nothing for one design system', () {
      expect(mixedDesignSystemLines([material]), isEmpty);
      expect(mixedDesignSystemLines([cupertino]), isEmpty);
      expect(mixedDesignSystemLines(const []), isEmpty);
    });
  });

  group('parsePubspec', () {
    test('reads sections, names, lines, values and sources', () {
      final entries = parsePubspec('''
name: sample
dependencies:
  flutter:
    sdk: flutter
  meta: ^1.0.0 # pinned
  other: "any"
dev_dependencies:
  test_support:
    path: ../test_support
flutter:
  uses-material-design: true
''');
      expect(entries.map((e) => e.name), [
        'flutter',
        'meta',
        'other',
        'test_support',
      ]);
      expect(entries.map((e) => e.line), [3, 5, 6, 8]);
      expect(entries[0].isFlutterSdk, isTrue);
      expect(entries[1].value, '^1.0.0');
      expect(entries[2].value, 'any');
      expect(entries[3].source, {'path': '../test_support'});
      expect(entries[3].section, 'dev_dependencies');
    });

    test('reads flow-style sections and sources', () {
      final entries = parsePubspec(
        'dependencies: {provider: ^6.0.0, xml: {git: https://example.com/x.git}}\n',
      );
      expect(entries.map((e) => e.name), ['provider', 'xml']);
      expect(entries[1].source.containsKey('git'), isTrue);
    });

    test('a file with no map reads as no entries', () {
      expect(parsePubspec('- a\n'), isEmpty);
    });
  });

  group('pubspec rules through the CLI', () {
    Future<String> reported(String pubspec, {String path = _appPubspec}) async {
      final repo = await _repo({path: pubspec});
      final result = await _run(repo, _boundaries);
      return '${result.stderr}';
    }

    test('BOUND-9 names each banned dependency', () async {
      final text = await reported(
        '${_appHeader}dependencies:\n  provider: ^6.0.0\ndev_dependencies:\n  mockito: ^5.0.0\n',
      );
      expect(text, contains('app/pubspec.yaml:3: [BOUND-9]'));
      expect(text, contains('app/pubspec.yaml:5: [BOUND-9]'));
      expect(text, contains('use the stack in .agents/rules/code-quality.md'));
    });

    test('BOUND-9 names every banned dependency', () async {
      const names = [
        'bloc',
        'flutter_bloc',
        'freezed',
        'get_it',
        'provider',
        'mockito',
        'hive',
      ];
      final text = await reported(
        '${_appHeader}dependencies:\n${names.map((n) => '  $n: ^1.0.0\n').join()}',
      );
      for (var i = 0; i < names.length; i++) {
        expect(text, contains('app/pubspec.yaml:${i + 3}: [BOUND-9]'));
      }
    });

    test('BOUND-10 bans a flutter_ package in domain', () async {
      final text = await reported(
        'name: domain\ndependencies:\n  flutter_riverpod: ^3.0.0\n',
        path: _domainPubspec,
      );
      expect(text, contains('$_domainPubspec:3: [BOUND-10]'));
    });

    test('BOUND-10 bans Flutter in domain and not in app', () async {
      final text = await reported(
        'name: domain\ndependencies:\n  flutter:\n    sdk: flutter\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n',
        path: _domainPubspec,
      );
      expect(text, contains('$_domainPubspec:3: [BOUND-10]'));
      expect(text, contains('$_domainPubspec:6: [BOUND-10]'));
      expect(text, contains('keep them pure Dart'));
      expect(text, isNot(contains('app/pubspec.yaml:3: [BOUND-10]')));
    });

    test('BOUND-19 bans test_support outside dev_dependencies', () async {
      final text = await reported(
        '${_appHeader}dependencies:\n  test_support:\n    path: ../packages/test_support\n',
      );
      expect(text, contains('app/pubspec.yaml:3: [BOUND-19]'));
    });

    test('BOUND-9 and BOUND-20 read flow-style dependencies', () async {
      final text = await reported(
        '${_appHeader}dependencies: {provider: ^6.0.0, xml: {git: https://example.com/x.git}}\n',
      );
      expect(text, contains('app/pubspec.yaml:2: [BOUND-9]'));
      expect(text, contains('app/pubspec.yaml:2: [BOUND-20]'));
    });

    test('BOUND-20 bans any, git and overrides', () async {
      final text = await reported(
        '${_appHeader}dependencies:\n  a: any\n  b:\n    git: https://example.com/b.git\n  c:\n    version: any\ndependency_overrides:\n  d: ^1.0.0\n',
      );
      for (final line in [3, 4, 6, 9]) {
        expect(text, contains('app/pubspec.yaml:$line: [BOUND-20]'));
      }
    });

    test('a clean pubspec passes', () async {
      final repo = await _repo({});
      final result = await _run(repo, _boundaries);
      expect(result.exitCode, 0);
    });

    test('--base ignores a pubspec that is not edited', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  provider: ^6.0.0\n',
      });
      final result = await _runOnFeature(repo, {
        _domainPubspec: '$_cleanPubspec\n',
      });
      expect(result.exitCode, 0);
    });

    test('--base reports an edited pubspec', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  provider: ^6.0.0\n',
      });
      final result = await _runOnFeature(repo, {
        _appPubspec: '${_appHeader}dependencies:\n  provider: ^6.1.0\n',
      });
      expect('${result.stderr}', contains('app/pubspec.yaml:3: [BOUND-9]'));
    });
  });

  group('import graph through the CLI', () {
    test('BOUND-8 reports every member of a package import cycle', () async {
      final repo = await _repo({
        _importerPath: _crossImport,
        _importedPath: _backImport,
      });
      final result = await _run(repo, _boundaries);
      expect(result.exitCode, 1);
      expect('${result.stderr}', contains('$_importerPath:1: [BOUND-8]'));
      expect('${result.stderr}', contains('$_importedPath:1: [BOUND-8]'));
      expect('${result.stderr}', contains('extract the shared type'));
    });

    test('BOUND-8 follows relative, export and conditional edges', () async {
      final repo = await _repo({
        'app/lib/a.dart': "export 'b.dart';\n",
        'app/lib/b.dart':
            "import 'c.dart'\n    if (dart.library.io) 'a.dart';\n",
        'app/lib/c.dart': '',
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', contains('app/lib/a.dart:1: [BOUND-8]'));
      expect('${result.stderr}', contains('app/lib/b.dart:1: [BOUND-8]'));
      expect('${result.stderr}', isNot(contains('app/lib/c.dart')));
    });

    test('BOUND-8 reports a file that imports itself', () async {
      final repo = await _repo({
        _importerPath: "import 'package:spendwise/importer.dart';\n",
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', contains('$_importerPath:1: [BOUND-8]'));
    });

    test(
      'BOUND-8 ignores dart: libraries, parent paths and acyclic imports',
      () async {
        final repo = await _repo({
          'app/lib/x/leaf.dart':
              "import 'dart:async';\nimport '../top.dart';\n",
          'app/lib/top.dart': '',
        });
        final result = await _run(repo, _boundaries);
        expect(result.exitCode, 0);
      },
    );

    test('--base reports a cycle when a member is edited', () async {
      final repo = await _repo({
        _importerPath: _crossImport,
        _importedPath: _backImport,
      });
      final result = await _runOnFeature(repo, {
        _importerPath: '$_crossImport\n',
      });
      expect('${result.stderr}', contains('[BOUND-8]'));
    });

    test('--base ignores a cycle when no member is edited', () async {
      final repo = await _repo({
        _importerPath: _crossImport,
        _importedPath: _backImport,
      });
      final result = await _runOnFeature(repo, {'app/lib/other.dart': '\n'});
      expect(result.exitCode, 0);
    });

    test('BOUND-21 reports a declared dependency no file imports', () async {
      final repo = await _repo({
        _appPubspec:
            '${_appHeader}dependencies:\n  meta: ^1.0.0\n  xml: ^7.0.0\n',
        _importerPath: "import 'package:meta/meta.dart';\n",
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', contains('$_appPubspec:4: [BOUND-21]'));
      expect('${result.stderr}', isNot(contains('$_appPubspec:3:')));
      expect('${result.stderr}', contains('remove it from the pubspec.yaml'));
    });

    test('BOUND-21 counts imports in tests and analysis_options', () async {
      final repo = await _repo({
        _appPubspec:
            '${_appHeader}dependencies:\n  meta: ^1.0.0\ndev_dependencies:\n  lints: ^6.0.0\n  test: ^1.0.0\n  build_runner: ^2.0.0\n',
        'app/test/a_test.dart':
            "import 'package:test/test.dart';\nimport 'package:meta/meta.dart';\n",
        'app/analysis_options.yaml':
            'include: package:lints/recommended.yaml\n',
      });
      final result = await _run(repo, _boundaries);
      expect(result.exitCode, 0);
    });

    test('BOUND-21 follows a relative analysis_options include', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dev_dependencies:\n  lints: ^6.0.0\n',
        'app/analysis_options.yaml': 'include: ../analysis_options.yaml\n',
        'analysis_options.yaml': 'include: package:lints/recommended.yaml\n',
      });
      final result = await _run(repo, _boundaries);
      expect(result.exitCode, 0);
    });

    test('BOUND-21 ignores a package: string that is not an import', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
        _importerPath: "const text = 'package:xml/xml.dart';\n",
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', contains('$_appPubspec:3: [BOUND-21]'));
    });

    test('BOUND-21 counts a conditional import', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
        _importerPath:
            "import 'dart:async'\n    if (dart.library.io) 'package:xml/xml.dart';\n",
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', isNot(contains('[BOUND-21]')));
    });

    test('BOUND-21 checks a package whose only change is a deletion', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
        _importerPath: "import 'package:xml/xml.dart';\n",
      });
      final result = await _runOnFeature(repo, {}, deletes: [_importerPath]);
      expect('${result.stderr}', contains('$_appPubspec:3: [BOUND-21]'));
    });

    test('BOUND-21 checks a package that a file is renamed out of', () async {
      for (final mode in [
        ['--base', _mainBranch],
        ['--staged'],
      ]) {
        final repo = await _repo({
          _domainPubspec: '${_cleanPubspec}dependencies:\n  meta: ^1.0.0\n',
          'packages/domain/lib/a.dart': "import 'package:meta/meta.dart';\n",
        });
        await _git(repo, ['switch', '-q', '-c', 'feature']);
        await _git(repo, ['mv', 'packages/domain/lib/a.dart', 'app/a.dart']);
        if (mode.first == '--base') {
          await _git(repo, ['commit', '-q', '-m', 'move']);
        }

        final result = await _run(repo, [...mode, '--group', 'boundaries']);

        expect(
          result.stderr,
          contains('$_domainPubspec:3: [BOUND-21]'),
          reason: mode.first,
        );
      }
    });

    test('BOUND-21 skips overrides and command-line tools', () async {
      final repo = await _repo({
        _appPubspec:
            '${_appHeader}dev_dependencies:\n  build_runner: ^2.0.0\n  coverage: ^1.0.0\n  drift_dev: ^2.0.0\ndependency_overrides:\n  unused: ^1.0.0\n',
      });
      final result = await _run(repo, _boundaries);
      expect('${result.stderr}', isNot(contains('[BOUND-21]')));
    });

    test('BOUND-21 skips a package with no edited file under --base', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
      });
      final result = await _runOnFeature(repo, {
        'packages/domain/lib/a.dart': '\n',
      });
      expect(result.exitCode, 0);
    });
  });
}

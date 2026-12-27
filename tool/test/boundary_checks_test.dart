import 'dart:io';

import 'package:test/test.dart';

import '../boundary_lines.dart';
import '../convention_rules.dart';
import '../import_graph.dart';
import '../pubspec_rules.dart';
import '../repo_packages.dart';
import '../ui_layers.dart';

import 'support/compiled_cli.dart';
import 'support/memory_files.dart';
import 'support/temp_repo.dart';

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
const _uiPath = 'app/lib/ui/a.dart';
const _bootPath = 'app/lib/boot/b.dart';
const _storePath = 'app/lib/persistence/c.dart';
const _uiToBoot = "import 'package:spendwise/boot/b.dart';\n";
const _bootToStore = "import 'package:spendwise/persistence/c.dart';\n";
const _driftImport = "import 'package:drift/drift.dart';\n";
const _appPackage = RepoPackage(path: 'app', name: 'spendwise');
const _shellFile = 'app/lib/ui/shell/shell.dart';
const _moneyFile = 'app/lib/ui/money/money.dart';
const _budgetsFile = 'app/lib/ui/budgets/budgets.dart';
const _plansFile = 'app/lib/ui/plans/plans.dart';
const _newFeatureFile = 'app/lib/ui/invoices/invoices.dart';
const _commonFile = 'app/lib/ui/common/common.dart';
const _themeFile = 'app/lib/ui/theme/theme.dart';
const _symbolMapFile = 'app/lib/ui/symbol_map.dart';
const _mainFile = 'app/lib/main.dart';
const _supportFile = 'app/test/support/host.dart';
const _budgetsTest = 'app/test/ui/budgets/budgets_test.dart';
const _budgetsHelper = 'app/test/ui/budgets/helper.dart';

List<String> _reach(Map<String, String> files, {Set<String>? selected}) => [
  for (final finding in uiReachFindings(_testGraph(files), selected: selected))
    '$finding',
];

String _found(String path, int line, List<String> chain) =>
    '${uiReachRule.at(path, line, detail: chain.join(' -> '))}';

String _imports(String path) =>
    "import 'package:spendwise/${path.substring('app/lib/'.length)}';\n";

const _supportImport = "import '../../support/host.dart';\n";

ImportGraph _testGraph(Map<String, String> files) =>
    importGraph(const [_appPackage], MemoryFiles(files));

List<String> _layers(Map<String, String> files, {Set<String>? selected}) => [
  for (final finding in uiLayerFindings(_testGraph(files), selected: selected))
    '$finding',
];

List<String> _testLayers(Map<String, String> files, {Set<String>? selected}) =>
    [
      for (final finding in uiTestLayerFindings(
        _testGraph(files),
        selected: selected,
      ))
        '$finding',
    ];

String _upward(List<String> chain, {int line = 1}) =>
    '${uiLayerRule.at(chain.first, line, detail: chain.join(' -> '))}';

String _reached(List<String> chain, {int line = 1}) =>
    '${uiTestLayerRule.at(chain.first, line, detail: chain.join(' -> '))}';

ConventionRule _rule(String id) =>
    conventionRules.firstWhere((rule) => rule.id == id);

Future<Directory> _repo(Map<String, String> files) async {
  final repo = temporaryDirectory('boundary_checks');
  await git(repo, ['init', '-q', '-b', _mainBranch]);
  writeFile(repo, _packagesListing, 'packages/domain\napp\n');
  writeFile(repo, _domainPubspec, _cleanPubspec);
  writeFile(repo, _appPubspec, _appHeader);
  writeFiles(repo, files);
  await git(repo, ['add', '.']);
  await git(repo, ['commit', '-q', '-m', 'base']);
  return repo;
}

Future<ProcessResult> _runOnFeature(
  Directory repo,
  Map<String, String> edits, {
  List<String> deletes = const [],
}) async {
  await git(repo, ['switch', '-q', '-c', 'feature']);
  writeFiles(repo, edits);
  for (final path in deletes) {
    File('${repo.path}/$path').deleteSync();
  }
  await git(repo, ['add', '-A']);
  await git(repo, ['commit', '-q', '-m', 'change']);
  final result = await runCli(_cli, repo, [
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
      final result = await runCli(_cli, repo, _boundaries);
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
      final result = await runCli(_cli, repo, _boundaries);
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
      final result = await runCli(_cli, repo, _boundaries);
      expect(result.exitCode, 1);
      expect('${result.stderr}', contains('$_importerPath:1: [BOUND-8]'));
      expect('${result.stderr}', contains('$_importedPath:1: [BOUND-8]'));
      expect('${result.stderr}', contains('extract the shared type'));
    });

    test('BOUND-8 reports a cycle between two test files', () async {
      final repo = await _repo({
        _budgetsTest: "import 'helper.dart';\n",
        _budgetsHelper: "import 'budgets_test.dart';\n",
      });
      final result = await runCli(_cli, repo, _boundaries);
      expect(result.exitCode, 1);
      expect('${result.stderr}', contains('$_budgetsTest:1: [BOUND-8]'));
      expect('${result.stderr}', contains('$_budgetsHelper:1: [BOUND-8]'));
    });

    test(
      'BOUND-8 accepts test files that import lib without a cycle',
      () async {
        final repo = await _repo({
          _importedPath: '',
          _supportFile: _imports(_importedPath),
          'app/test/importer_test.dart': _imports(_importedPath),
        });
        final result = await runCli(_cli, repo, _boundaries);
        expect(result.exitCode, 0);
      },
    );

    test('BOUND-8 follows relative, export and conditional edges', () async {
      final repo = await _repo({
        'app/lib/a.dart': "export 'b.dart';\n",
        'app/lib/b.dart':
            "import 'c.dart'\n    if (dart.library.io) 'a.dart';\n",
        'app/lib/c.dart': '',
      });
      final result = await runCli(_cli, repo, _boundaries);
      expect('${result.stderr}', contains('app/lib/a.dart:1: [BOUND-8]'));
      expect('${result.stderr}', contains('app/lib/b.dart:1: [BOUND-8]'));
      expect('${result.stderr}', isNot(contains('app/lib/c.dart')));
    });

    test('BOUND-8 reports a file that imports itself', () async {
      final repo = await _repo({
        _importerPath: "import 'package:spendwise/importer.dart';\n",
      });
      final result = await runCli(_cli, repo, _boundaries);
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
        final result = await runCli(_cli, repo, _boundaries);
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
      final result = await runCli(_cli, repo, _boundaries);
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
      final result = await runCli(_cli, repo, _boundaries);
      expect(result.exitCode, 0);
    });

    test('BOUND-21 follows a relative analysis_options include', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dev_dependencies:\n  lints: ^6.0.0\n',
        'app/analysis_options.yaml': 'include: ../analysis_options.yaml\n',
        'analysis_options.yaml': 'include: package:lints/recommended.yaml\n',
      });
      final result = await runCli(_cli, repo, _boundaries);
      expect(result.exitCode, 0);
    });

    test('BOUND-21 ignores a package: string that is not an import', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
        _importerPath: "const text = 'package:xml/xml.dart';\n",
      });
      final result = await runCli(_cli, repo, _boundaries);
      expect('${result.stderr}', contains('$_appPubspec:3: [BOUND-21]'));
    });

    test('BOUND-21 counts a conditional import', () async {
      final repo = await _repo({
        _appPubspec: '${_appHeader}dependencies:\n  xml: ^7.0.0\n',
        _importerPath:
            "import 'dart:async'\n    if (dart.library.io) 'package:xml/xml.dart';\n",
      });
      final result = await runCli(_cli, repo, _boundaries);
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
        await git(repo, ['switch', '-q', '-c', 'feature']);
        await git(repo, ['mv', 'packages/domain/lib/a.dart', 'app/a.dart']);
        if (mode.first == '--base') {
          await git(repo, ['commit', '-q', '-m', 'move']);
        }

        final result = await runCli(_cli, repo, [
          ...mode,
          '--group',
          'boundaries',
        ]);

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
      final result = await runCli(_cli, repo, _boundaries);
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

  group('BOUND-23 UI reach', () {
    for (final folder in ['persistence', 'import', 'ledger']) {
      test('reports $folder/ through one and two boot files', () {
        final banned = 'app/lib/$folder/c.dart';
        final toBanned = "import 'package:spendwise/$folder/c.dart';\n";

        final one = _reach({
          _uiPath: _uiToBoot,
          _bootPath: toBanned,
          banned: '',
        });
        final two = _reach({
          _uiPath: _uiToBoot,
          _bootPath: "import 'd.dart';\n",
          'app/lib/boot/d.dart': toBanned,
          banned: '',
        });

        expect(one, [
          _found(_uiPath, 1, [_uiPath, _bootPath, banned]),
        ]);
        expect(two, [
          _found(_uiPath, 1, [
            _uiPath,
            _bootPath,
            'app/lib/boot/d.dart',
            banned,
          ]),
        ]);
      });
    }

    test('reports Drift behind a boot file and in the UI file itself', () {
      const drift = 'package:drift/drift.dart';
      const own = 'app/lib/ui/own.dart';

      final found = _reach({
        _uiPath: _uiToBoot,
        _bootPath: _driftImport,
        own: '\n$_driftImport',
      });

      expect(found, [
        _found(_uiPath, 1, [_uiPath, _bootPath, drift]),
        _found(own, 2, [own, drift]),
      ]);
    });

    test('follows exports', () {
      final found = _reach({
        _uiPath: "export 'package:spendwise/boot/b.dart';\n",
        _bootPath: "export 'package:spendwise/persistence/c.dart';\n",
        _storePath: '',
      });

      expect(found, hasLength(1));
    });

    test('passes a tree where no UI file reaches a banned target', () {
      final found = _reach({
        _uiPath: _uiToBoot,
        _bootPath: '',
        'app/lib/boot/runtime.dart': _bootToStore,
        _storePath: _driftImport,
      });

      expect(found, isEmpty);
    });

    test('reports only the UI file whose own import leaves ui/', () {
      final found = _reach({
        'app/lib/ui/outer.dart': "import 'a.dart';\n",
        _uiPath: _uiToBoot,
        _bootPath: _bootToStore,
        _storePath: '',
      });

      expect(found, [
        _found(_uiPath, 1, [_uiPath, _bootPath, _storePath]),
      ]);
    });

    test('reports the shortest chain at its own import line', () {
      final found = _reach({
        _uiPath: "import 'package:spendwise/boot/a.dart';\n$_uiToBoot",
        'app/lib/boot/a.dart': "import 'd.dart';\n",
        'app/lib/boot/d.dart': _bootToStore,
        _bootPath: _bootToStore,
        _storePath: '',
      });

      expect(found, [
        _found(_uiPath, 2, [_uiPath, _bootPath, _storePath]),
      ]);
    });

    test('a changed set picks a chain through a changed file', () {
      const longer = 'app/lib/boot/d.dart';
      const changed = 'app/lib/boot/e.dart';
      final files = {
        _uiPath: "$_uiToBoot import 'package:spendwise/boot/d.dart';\n",
        _bootPath: _bootToStore,
        longer: "import 'e.dart';\n",
        changed: _bootToStore,
        _storePath: '',
      };

      expect(_reach(files, selected: {changed}), [
        _found(_uiPath, 2, [_uiPath, longer, changed, _storePath]),
      ]);
      expect(_reach(files, selected: {'app/lib/other.dart'}), isEmpty);
    });

    test('the CLI reports the chain', () async {
      final repo = await _repo({
        _uiPath: _uiToBoot,
        _bootPath: _bootToStore,
        _storePath: '',
      });

      final result = await runCli(_cli, repo, _boundaries);

      expect(result.exitCode, 1);
      expect(
        '${result.stderr}',
        contains(_found(_uiPath, 1, [_uiPath, _bootPath, _storePath])),
      );
    });

    test('--base reports a chain when only the middle file changed', () async {
      final repo = await _repo({
        _uiPath: _uiToBoot,
        _bootPath: '',
        _storePath: '',
      });

      final result = await _runOnFeature(repo, {_bootPath: _bootToStore});

      expect('${result.stderr}', contains('$_uiPath:1: [BOUND-23]'));
    });
  });

  group('BOUND-24 UI layers', () {
    const allowed = {
      'shell to money': (_shellFile, _moneyFile),
      'shell to a feature': (_shellFile, _plansFile),
      'money to a feature': (_moneyFile, _plansFile),
      'money to common': (_moneyFile, _commonFile),
      'a feature to common': (_plansFile, _commonFile),
      'a feature to base': (_plansFile, _themeFile),
      'common to base': (_commonFile, _symbolMapFile),
      'base to base': (_symbolMapFile, _themeFile),
    };
    const banned = {
      'money to shell': (_moneyFile, _shellFile),
      'a feature to shell': (_plansFile, _shellFile),
      'a feature to money': (_plansFile, _moneyFile),
      'a feature to a feature': (_plansFile, _budgetsFile),
      'a new folder to a feature': (_newFeatureFile, _budgetsFile),
      'a feature to a new folder': (_budgetsFile, _newFeatureFile),
      'common to a feature': (_commonFile, _plansFile),
      'base to common': (_themeFile, _commonFile),
    };

    for (final MapEntry(key: name, value: (from, to)) in allowed.entries) {
      test('allows $name', () {
        expect(_layers({from: _imports(to), to: ''}), isEmpty);
      });
    }

    for (final MapEntry(key: name, value: (from, to)) in banned.entries) {
      test('reports $name', () {
        final found = _layers({from: '\n${_imports(to)}', to: ''});

        expect(found, [
          _upward([from, to], line: 2),
        ]);
      });
    }

    test('allows a file to import its own folder', () {
      const other = 'app/lib/ui/plans/other.dart';

      expect(_layers({_plansFile: _imports(other), other: ''}), isEmpty);
    });

    test('follows exports', () {
      final found = _layers({
        _commonFile: "export 'package:spendwise/ui/plans/plans.dart';\n",
        _plansFile: '',
      });

      expect(found, [
        _upward([_commonFile, _plansFile]),
      ]);
    });

    test('reports every offending import of one file', () {
      final found = _layers({
        _commonFile: '${_imports(_shellFile)}${_imports(_plansFile)}',
        _shellFile: '',
        _plansFile: '',
      });

      expect(found, [
        _upward([_commonFile, _plansFile], line: 2),
        _upward([_commonFile, _shellFile]),
      ]);
    });

    test('reaches UI through a boot file and stops at that file', () {
      final found = _layers({
        _plansFile: _uiToBoot,
        _bootPath: _imports(_commonFile),
        _commonFile: _imports(_moneyFile),
        _moneyFile: '',
      });

      expect(found, [
        _upward([_commonFile, _moneyFile]),
      ]);
    });

    test('reports a higher layer behind a boot file', () {
      final found = _layers({
        _plansFile: _uiToBoot,
        _bootPath: _imports(_shellFile),
        _shellFile: '',
      });

      expect(found, [
        _upward([_plansFile, _bootPath, _shellFile]),
      ]);
    });

    test('a changed set reports a chain through its middle file', () {
      const longer = 'app/lib/boot/d.dart';
      const middle = 'app/lib/boot/e.dart';
      final files = {
        _plansFile: "$_uiToBoot import 'package:spendwise/boot/d.dart';\n",
        _bootPath: _imports(_shellFile),
        longer: "import 'e.dart';\n",
        middle: _imports(_shellFile),
        _shellFile: '',
      };

      expect(_layers(files, selected: {middle}), [
        _upward([_plansFile, longer, middle, _shellFile], line: 2),
      ]);
      expect(_layers(files, selected: {'app/lib/other.dart'}), isEmpty);
    });

    test('the CLI reports the import', () async {
      final repo = await _repo({
        _plansFile: _imports(_budgetsFile),
        _budgetsFile: '',
      });

      final result = await runCli(_cli, repo, _boundaries);

      expect(result.exitCode, 1);
      expect('${result.stderr}', contains(_upward([_plansFile, _budgetsFile])));
    });
  });

  group('BOUND-25 UI test reach', () {
    const allowed = {
      'a shell test to money': ('shell', _moneyFile),
      'a money test to a feature': ('money', _plansFile),
      'a feature test to its feature': ('plans', _plansFile),
      'a feature test to common': ('plans', _commonFile),
      'a common test to base': ('common', _themeFile),
      'a base test to base': ('format', _themeFile),
    };
    const banned = {
      'a money test to shell': ('money', _shellFile),
      'a feature test to shell': ('plans', _shellFile),
      'a feature test to money': ('plans', _moneyFile),
      'a feature test to another feature': ('plans', _budgetsFile),
      'a new folder test to a feature': ('invoices', _budgetsFile),
      'a common test to a feature': ('common', _plansFile),
      'a base test to common': ('theme', _commonFile),
      'a symbol map test to common': ('symbol_map', _commonFile),
    };

    for (final MapEntry(key: name, value: (unit, to)) in allowed.entries) {
      test('allows $name', () {
        final path = 'app/test/ui/$unit/a_test.dart';

        expect(_testLayers({path: _imports(to), to: ''}), isEmpty);
      });
    }

    for (final MapEntry(key: name, value: (unit, to)) in banned.entries) {
      test('reports $name', () {
        final path = 'app/test/ui/$unit/a_test.dart';

        expect(_testLayers({path: _imports(to), to: ''}), [
          _reached([path, to]),
        ]);
      });
    }

    test('reports the shell behind a support helper', () {
      final found = _testLayers({
        _budgetsTest: _supportImport,
        _supportFile: _imports(_shellFile),
        _shellFile: '',
      });

      expect(found, [
        _reached([_budgetsTest, _supportFile, _shellFile]),
      ]);
    });

    test('reports the shell behind main.dart', () {
      final found = _testLayers({
        _budgetsTest: _imports(_mainFile),
        _mainFile: _imports(_shellFile),
        _shellFile: '',
      });

      expect(found, [
        _reached([_budgetsTest, _mainFile, _shellFile]),
      ]);
    });

    test('checks only the first UI file of a chain', () {
      final found = _testLayers({
        _budgetsTest: _imports(_budgetsFile),
        _budgetsFile: _imports(_shellFile),
        _shellFile: '',
      });

      expect(found, isEmpty);
    });

    test('reports a helper that is not a test file', () {
      final found = _testLayers({
        _budgetsHelper: _imports(_plansFile),
        _plansFile: '',
      });

      expect(found, [
        _reached([_budgetsHelper, _plansFile]),
      ]);
    });

    test('reports a file directly under test/ui', () {
      const path = 'app/test/ui/loose_test.dart';

      expect(_testLayers({path: ''}), [
        _reached([path]),
      ]);
      expect(_testLayers({path: ''}, selected: {_shellFile}), isEmpty);
    });

    test('reports only the shortest chain of a file', () {
      final found = _testLayers({
        _budgetsTest: '$_supportImport${_imports(_plansFile)}',
        _supportFile: _imports(_shellFile),
        _shellFile: '',
        _plansFile: '',
      });

      expect(found, [
        _reached([_budgetsTest, _plansFile], line: 2),
      ]);
    });

    test('a changed set reports a chain when only the middle changed', () {
      final files = {
        _budgetsTest: _supportImport,
        _supportFile: _imports(_shellFile),
        _shellFile: '',
      };

      expect(_testLayers(files, selected: {_supportFile}), [
        _reached([_budgetsTest, _supportFile, _shellFile]),
      ]);
      expect(_testLayers(files, selected: {_plansFile}), isEmpty);
    });

    test('the CLI reports the chain', () async {
      final repo = await _repo({
        _budgetsTest: _supportImport,
        _supportFile: _imports(_shellFile),
        _shellFile: '',
      });

      final result = await runCli(_cli, repo, _boundaries);

      expect(result.exitCode, 1);
      expect(
        '${result.stderr}',
        contains(_reached([_budgetsTest, _supportFile, _shellFile])),
      );
    });

    test('--base reports a chain when only the helper changed', () async {
      final repo = await _repo({
        _budgetsTest: _supportImport,
        _supportFile: '',
        _shellFile: '',
      });

      final result = await _runOnFeature(repo, {
        _supportFile: _imports(_shellFile),
      });

      expect('${result.stderr}', contains('$_budgetsTest:1: [BOUND-25]'));
    });
  });

  group('UI and boot import rules through the CLI', () {
    test('BOUND-1 reports a UI import of import/', () async {
      final repo = await _repo({
        _uiPath: "import 'package:spendwise/import/c.dart';\n",
      });

      final result = await runCli(_cli, repo, _boundaries);

      expect('${result.stderr}', contains('$_uiPath:1: [BOUND-1]'));
    });

    test('BOUND-22 reports a boot file that imports ui/', () async {
      final repo = await _repo({
        _bootPath: "import 'package:spendwise/ui/a.dart';\n",
        'app/lib/boot/clean.dart': "import 'b.dart';\n",
        _uiPath: '',
      });

      final result = await runCli(_cli, repo, _boundaries);

      expect('${result.stderr}', contains('$_bootPath:1: [BOUND-22]'));
      expect('${result.stderr}', isNot(contains('clean.dart')));
    });
  });
}

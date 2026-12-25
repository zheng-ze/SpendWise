import 'dart:io';

import 'package:test/test.dart';

import '../lint_config_rules.dart';

import 'support/compiled_cli.dart';

final String _cli = compileConventions();

const _rootPath = 'analysis_options.yaml';
const _scriptPath = 'tool/analyze_changed.sh';
const _domainOptions = 'packages/domain/analysis_options.yaml';
const _pluginOptions = 'packages/spendwise_lints/analysis_options.yaml';
const _domainPubspec = 'packages/domain/pubspec.yaml';
const _include = 'include: ../../analysis_options.yaml\n';
const _analysisOptions = 'packages/analysis/analysis_options.yaml';
const _plugins =
    'plugins:\n  spendwise_lints:\n    path: ../../packages/spendwise_lints\n';
const _script = 'dart analyze --fatal-infos --fatal-warnings\n';
const _strict =
    'analyzer:\n  language:\n    strict-casts: true\n'
    '    strict-inference: true\n    strict-raw-types: true\n';
const _pinned =
    'name: domain\ndev_dependencies:\n  very_good_analysis: 1.0.0\n';
const _pluginPubspec = 'packages/spendwise_lints/pubspec.yaml';
const _thirdPubspec = 'packages/analysis/pubspec.yaml';
const _sdkLints = [
  'no_literal_bool_comparisons',
  'prefer_void_to_null',
  'simple_directive_paths',
  'simplify_variable_pattern',
  'switch_on_type',
  'matching_super_parameters',
  'unnecessary_ignore',
  'unnecessary_unawaited',
  'use_null_aware_elements',
  'use_truncating_division',
];

String _root({Map<String, bool> overrides = const {}, String? include}) {
  final rules = {
    for (final name in requiredLints) name: true,
    'public_member_api_docs': false,
    ...overrides,
  };
  final base = include ?? 'package:very_good_analysis/analysis_options.yaml';
  final lines = rules.entries.map((e) => '    ${e.key}: ${e.value}\n');
  return 'include: $base\nlinter:\n  rules:\n${lines.join()}$_strict';
}

Map<String, String> _cleanRepo() => {
  'tool/packages.txt':
      'packages/domain dart\npackages/spendwise_lints dart\n'
      'packages/analysis dart\n',
  _rootPath: _root(),
  _scriptPath: '# dart analyze\n$_script',
  _domainOptions: '$_include$_plugins',
  _analysisOptions: '$_include$_plugins',
  _domainPubspec: _pinned,
  _pluginOptions:
      '${_include}linter:\n  rules:\n    non_constant_identifier_names: false\n',
  _pluginPubspec:
      'name: spendwise_lints\ndev_dependencies:\n'
      '  very_good_analysis: 1.0.0\n',
  _thirdPubspec: _pinned.replaceFirst('domain', 'analysis'),
};

Directory _write(Map<String, String> changes) {
  final repo = Directory.systemTemp.createTempSync('lint_config');
  addTearDown(() => repo.deleteSync(recursive: true));
  for (final entry in {..._cleanRepo(), ...changes}.entries) {
    final file = File('${repo.path}/${entry.key}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
  }
  return repo;
}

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

Future<String> _run(Directory repo, String mode) async {
  final result = await Process.run('dart', [
    _cli,
    mode,
    '--group',
    lintsGroup,
  ], workingDirectory: repo.path);
  return '${result.stderr}';
}

Future<String> _findings(Map<String, String> changes) async {
  final repo = _write(changes);
  await _git(repo, ['init', '-q']);
  final found = await _run(repo, '--all');
  return found;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  test('a shared, pinned and strict setup is clean', () async {
    expect(await _findings({}), isEmpty);
  });

  test('LINT-1 and LINT-4 report an analyze run without fatal flags', () async {
    final found = await _findings({_scriptPath: 'dart analyze\n'});

    expect(found, contains('$_scriptPath:1: [LINT-1]'));
    expect(found, contains('$_scriptPath:1: [LINT-4]'));
  });

  test('LINT-2 reports a package that does not include the root', () async {
    final found = await _findings({
      _domainOptions: 'include: package:lints/core.yaml\n',
    });

    expect(found, contains('$_domainOptions:1: [LINT-2]'));
  });

  test('LINT-2 reports a package lint list', () async {
    final found = await _findings({
      _domainOptions: '${_include}linter:\n  rules:\n    avoid_print: false\n',
    });

    expect(found, contains('$_domainOptions:2: [LINT-2]'));
  });

  test('LINT-2 limits the plugin package to its one opt-out', () async {
    final found = await _findings({
      _pluginOptions: '${_include}linter:\n  rules:\n    avoid_print: false\n',
    });

    expect(found, contains('$_pluginOptions:2: [LINT-2]'));
  });

  test('LINT-2 and LINT-3 report severity overrides that hide lints', () async {
    final found = await _findings({
      _rootPath: '${_root()}  errors:\n    dead_code: ignore\n',
      _domainOptions: '${_include}analyzer:\n  errors:\n    todo: ignore\n',
    });

    expect(found, contains('[LINT-3]'));
    expect(found, contains('$_domainOptions:3: [LINT-2]'));
  });

  test('LINT-2 reports a package without the plugin block', () async {
    final found = await _findings({_domainOptions: _include});

    expect(found, contains('$_domainOptions:1: [LINT-2]'));
  });

  test('LINT-2 reports a wrong plugin path', () async {
    final wrong = _plugins.replaceFirst('../../', '../');
    final found = await _findings({_domainOptions: '$_include$wrong'});

    expect(found, contains('$_domainOptions:2: [LINT-2]'));
  });

  test('LINT-2 reports a plugin block that turns rules off', () async {
    const off = '    diagnostics:\n      data_4: false\n';
    final found = await _findings({_domainOptions: '$_include$_plugins$off'});

    expect(found, contains('$_domainOptions:2: [LINT-2]'));
  });

  test('LINT-2 reports a package without analysis options', () async {
    final repo = _write({});
    File('${repo.path}/$_domainOptions').deleteSync();
    await _git(repo, ['init', '-q']);

    final found = await _run(repo, '--all');

    expect(found, contains('$_domainOptions:1: [LINT-2]'));
  });

  test('LINT-3 reports a removed vetted or root lint', () async {
    for (final name in [vettedLints.first, requiredLints.last]) {
      final found = await _findings({
        _rootPath: _root().replaceFirst('    $name: true\n', ''),
      });

      expect(found, contains('[LINT-3]'), reason: name);
    }
  });

  test('LINT-3 reports an opt-out that is not recorded', () async {
    final found = await _findings({
      _rootPath: _root(overrides: {'one_member_abstracts': false}),
    });

    expect(found, contains('[LINT-3]'));
  });

  test('LINT-3 reports a missing base lint set', () async {
    final found = await _findings({
      _rootPath: _root(include: 'package:lints/core.yaml'),
    });

    expect(found, contains('$_rootPath:1: [LINT-3]'));
  });

  test('LINT-3 reports an unpinned lint package', () async {
    final found = await _findings({
      _domainPubspec: _pinned.replaceFirst('1.0.0', '^1.0.0'),
    });

    expect(found, contains('$_domainPubspec:3: [LINT-3]'));
  });

  test('LINT-1 and LINT-4 report a script that never analyzes', () async {
    final found = await _findings({_scriptPath: 'dart format .\n'});

    expect(found, contains('[LINT-1]'));
    expect(found, contains('[LINT-4]'));
  });

  test('LINT-2 reports a package formatter override', () async {
    final found = await _findings({
      _domainOptions: '${_include}formatter:\n  page_width: 120\n',
    });

    expect(found, contains('$_domainOptions:2: [LINT-2]'));
  });

  test('LINT-2 and LINT-3 report an exclude that is not allowed', () async {
    const exclude = 'analyzer:\n  exclude:\n    - lib/**\n';
    final found = await _findings({
      _rootPath: '${_root()}  exclude:\n    - lib/**\n',
      _domainOptions: '$_include$exclude',
    });

    expect(found, contains('[LINT-3]'));
    expect(found, contains('$_domainOptions:4: [LINT-2]'));
  });

  test('LINT-3 reports packages that pin different versions', () async {
    final found = await _findings({
      _domainPubspec: _pinned.replaceFirst('1.0.0', '2.0.0'),
    });

    expect(found, contains('[LINT-3]'));
  });

  test('LINT-2 reports a package that sets a strict mode', () async {
    final found = await _findings({
      _domainOptions:
          '${_include}analyzer:\n  language:\n    strict-casts: false\n',
    });

    expect(found, contains('$_domainOptions:3: [LINT-2]'));
  });

  test('LINT-3 reports a root without a strict mode', () async {
    for (final mode in [
      'strict-casts',
      'strict-inference',
      'strict-raw-types',
    ]) {
      final found = await _findings({
        _rootPath: _root().replaceFirst('$mode: true', '$mode: false'),
      });

      expect(found, contains('[LINT-3]'), reason: mode);
    }
  });

  test('LINT-3 reports every spelling that silences a diagnostic', () async {
    for (final severity in ['false', '"false"', 'Ignore']) {
      final found = await _findings({
        _rootPath: '${_root()}  errors:\n    dead_code: $severity\n',
      });

      expect(found, contains('[LINT-3]'), reason: severity);
    }
  });

  test('LINT-3 checks every pin when one pubspec is edited', () async {
    final repo = _write({});
    await _git(repo, ['init', '-q']);
    await _git(repo, ['add', '-A']);
    await _git(repo, ['commit', '-qm', 'test: base']);
    final bumped = _pinned.replaceFirst('1.0.0', '2.0.0');
    File('${repo.path}/$_domainPubspec').writeAsStringSync(bumped);
    File('${repo.path}/$_thirdPubspec').writeAsStringSync(bumped);
    await _git(repo, ['add', '-A']);

    final found = await _run(repo, '--staged');

    expect(found, contains('$_pluginPubspec:3: [LINT-3]'));
  });

  test('LINT-3 requires the added SDK lints', () async {
    for (final name in _sdkLints) {
      final found = await _findings({
        _rootPath: _root().replaceFirst('    $name: true\n', ''),
      });

      expect(found, contains('[LINT-3]'), reason: name);
    }
  });
}

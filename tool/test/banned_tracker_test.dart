import 'dart:io';

import 'package:test/test.dart';

import '../convention_rules.dart';
import '../dart_imports.dart';
import '../effective_lints.dart';
import '../findings.dart';
import '../git_rules.dart';
import '../hygiene_rules.dart';
import '../import_graph.dart';
import '../knowledge_rules.dart';
import '../lint_config_rules.dart';
import '../pubspec_rules.dart';

const _trackerFile = '../docs/BANNED.md';
const _pluginRulesDirectory = '../packages/spendwise_lints/lib/src/rules';
const _repoRoot = '..';
const _packageList = 'packages.txt';
const _packagesDirectory = '../packages';
const _pubspecFile = 'pubspec.yaml';
const _pluginPackage = 'spendwise_lints';
const _optionsFile = 'analysis_options.yaml';
const _libDirectory = 'lib';
const _regexMechanism = 'regex';
const _pluginMechanism = 'plugin';
const _lintMechanism = 'lint';
const _gitMechanism = 'git';
const _pubspecMechanism = 'pubspec';
const _graphMechanism = 'graph';
const _configMechanism = 'config';
const _hygieneMechanism = 'hygiene';
const _ciMechanism = 'ci';
const _rootOptionsFile = '../analysis_options.yaml';
const _enforcedStatus = 'enforced';
const _columnCount = 7;
const _separator = '|';

const _pureDiagnosticNames = {
  'deprecated_member_use',
  'duplicate_import',
  'unnecessary_import',
};

final _lintNames = RegExp(r'\b[a-z0-9]+(?:_[a-z0-9]+)+\b');
final Map<String, List<RepoRule>> _ruleSets = {
  _regexMechanism: conventionRules,
  _gitMechanism: gitRules,
  _pubspecMechanism: pubspecRules,
  _graphMechanism: graphRules,
  _configMechanism: lintConfigRules,
  _hygieneMechanism: [...hygieneRules, ...knowledgeRules],
  _ciMechanism: ciRules,
};
final _pluginRuleId = RegExp(r"super\(\s*'([A-Z0-9]+-\d+)'");

class _Row {
  _Row(List<String> cells)
    : id = cells[0],
      banned = cells[1],
      alternative = cells[2],
      mechanism = cells[3],
      status = cells[6];

  final String id;
  final String banned;
  final String alternative;
  final String mechanism;
  final String status;
}

List<_Row> _parseRows() {
  final rows = <_Row>[];
  for (final line in File(_trackerFile).readAsLinesSync()) {
    if (!line.startsWith(_separator)) continue;
    final cells = line
        .split(_separator)
        .map((cell) => cell.trim())
        .where((cell) => cell.isNotEmpty)
        .toList();
    if (cells.length != _columnCount) continue;
    rows.add(_Row(cells));
  }
  return rows.where((row) => row.id != 'Rule id' && row.id != '---').toList();
}

final List<_Row> _rows = _parseRows();

Set<String> _rowIds(String mechanism) => _rows
    .where((row) => row.mechanism == mechanism && row.status == _enforcedStatus)
    .map((row) => row.id)
    .toSet();

Set<String> _pluginRuleIds() {
  final directory = Directory(_pluginRulesDirectory);
  if (!directory.existsSync()) return {};
  final ids = <String>{};
  for (final file in directory.listSync().whereType<File>()) {
    final matches = _pluginRuleId.allMatches(file.readAsStringSync());
    ids.addAll(matches.map((match) => match.group(1)!));
  }
  return ids;
}

List<String> _listedPackages() => File(_packageList)
    .readAsLinesSync()
    .where((line) => line.isNotEmpty && !line.startsWith('#'))
    .map((line) => line.split(' ').first)
    .toList();

List<File> _packageOptions() => [
  for (final package in _listedPackages())
    if (!package.endsWith(_pluginPackage))
      File('$_repoRoot/$package/$_optionsFile'),
];

String _sourceText() {
  final buffer = StringBuffer();
  for (final package in _listedPackages()) {
    final root = Directory('$_repoRoot/$package/$_libDirectory');
    if (!root.existsSync()) continue;
    final files = root.listSync(recursive: true).whereType<File>();
    for (final file in files.where((f) => f.path.endsWith(dartExtension))) {
      buffer.writeln(file.readAsStringSync());
    }
  }
  return buffer.toString();
}

List<_Row> _lintRows() =>
    _rows.where((row) => row.mechanism == _lintMechanism).toList();

List<String> _lintRowNames() => _lintRows()
    .expand((row) => _lintNames.allMatches(row.alternative))
    .map((match) => match.group(0)!)
    .toList();

LintSet? _effectiveLints() => effectiveLintSet(
  yamlMapOf(File(_rootOptionsFile).readAsStringSync()),
  repoRoot: _repoRoot,
);

void main() {
  group('banned tracker', () {
    test('parses a row for every table line', () {
      expect(_rows, isNotEmpty);
    });

    test('every enforced plugin rule has a row and every row has a rule', () {
      expect(_rowIds(_pluginMechanism), _pluginRuleIds());
    });

    test('the effective lint set enforces every required and row lint', () {
      final lints = _effectiveLints()!;
      final named = _lintRowNames().toSet().difference(_pureDiagnosticNames);
      final missing = {
        ...requiredLints,
        ...named,
      }.where((name) => !lints.enforces(name));
      expect(missing, isEmpty);
    });

    test('no row diagnostic is silenced', () {
      final silenced = _effectiveLints()!.silenced;
      expect(_lintRowNames().where(silenced.contains), isEmpty);
    });

    test('the effective set keeps every strict mode', () {
      expect(_effectiveLints()!.strictModes, {
        'strict-casts',
        'strict-inference',
        'strict-raw-types',
      });
    });

    test('LINT-3 requires every lint that a row names', () {
      final named = _lintRowNames().toSet().difference(_pureDiagnosticNames);
      expect(named.difference(requiredLints.toSet()), isEmpty);
    });

    test('every lint row names a check', () {
      final silent = _lintRows()
          .where((row) => !_lintNames.hasMatch(row.alternative))
          .map((row) => row.id)
          .toList();
      expect(silent, isEmpty);
    });

    test('a pure diagnostic has no lint rule of its own', () {
      final enabled = _effectiveLints()!.enabled;
      expect(_pureDiagnosticNames.where(enabled.contains), isEmpty);
    });

    for (final MapEntry(key: mechanism, value: rules) in _ruleSets.entries) {
      test('every $mechanism rule has a row and every row has a rule', () {
        expect(_rowIds(mechanism), {for (final rule in rules) rule.id});
      });

      test('the $mechanism row text matches the failure message', () {
        final texts = {
          for (final rule in rules) rule.id: (rule.banned, rule.alternative),
        };
        final mismatched = _rows
            .where((row) => row.mechanism == mechanism)
            .where((row) => texts[row.id] != (row.banned, row.alternative));
        expect(mismatched.map((row) => row.id), isEmpty);
      });
    }

    test('every CI rule is reported by its workflow', () {
      for (final rule in ciRules) {
        final workflow = File('$_repoRoot/${rule.workflow}').readAsStringSync();
        final message = '[${rule.id}] ${rule.banned}; ${rule.alternative}';
        expect(workflow, contains(message), reason: rule.id);
      }
    });

    test('every row names a known mechanism', () {
      final known = {..._ruleSets.keys, _pluginMechanism, _lintMechanism};
      final unknown = _rows.where((row) => !known.contains(row.mechanism));
      expect(unknown.map((row) => row.id), isEmpty);
    });

    test('the package list names every package directory', () {
      final onDisk = Directory(_packagesDirectory)
          .listSync()
          .whereType<Directory>()
          .where((dir) => File('${dir.path}/$_pubspecFile').existsSync())
          .map(
            (dir) => 'packages/${dir.uri.pathSegments.reversed.skip(1).first}',
          );
      expect(_listedPackages(), containsAll(onDisk));
    });

    test('every package declares the plugin', () {
      final declaring = RegExp(
        '^plugins:\\n\\s+$_pluginPackage:\\n\\s+path: \\S+$_pluginPackage\$',
        multiLine: true,
      );
      final missing = _packageOptions().where(
        (file) => !declaring.hasMatch(file.readAsStringSync()),
      );
      expect(missing.map((file) => file.path), isEmpty);
    });

    test('every allowed line still exists in the sources', () {
      final text = _sourceText();
      final stale = conventionRules
          .expand((rule) => rule.allowedLines)
          .where((line) => !text.contains(line));
      expect(stale, isEmpty);
    });
  });
}

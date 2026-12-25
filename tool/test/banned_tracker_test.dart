import 'dart:io';

import 'package:test/test.dart';

import '../convention_rules.dart';
import '../git_rules.dart';
import '../hygiene_rules.dart';
import '../import_graph.dart';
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

final _lintNames = RegExp(
  '(?:(?:avoid|deprecated|do_not_use)_[a-z_]+|use_rethrow_when_possible'
  '|use_string_buffers'
  '|throw_in_finally|control_flow_in_finally|unrelated_type_equality_checks'
  '|collection_methods_unrelated_type|cast_nullable_to_non_nullable'
  '|null_check_on_nullable_type_parameter|parameter_assignments'
  '|hash_and_equals|test_types_in_equals|unawaited_futures'
  '|cancel_subscriptions|close_sinks|implementation_imports'
  '|always_use_package_imports|depend_on_referenced_packages'
  '|secure_pubspec_urls|sort_pub_dependencies|directives_ordering'
  '|duplicate_import|unnecessary_import)',
);
final _pluginRuleName = RegExp(r"LintCode\(\s*'([a-z0-9_]+)'");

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

String _trackerId(String lintName) =>
    lintName.toUpperCase().replaceAll('_', '-');

Set<String> _pluginRuleIds() {
  final directory = Directory(_pluginRulesDirectory);
  if (!directory.existsSync()) return {};
  final ids = <String>{};
  for (final file in directory.listSync().whereType<File>()) {
    final matches = _pluginRuleName.allMatches(file.readAsStringSync());
    ids.addAll(matches.map((match) => _trackerId(match.group(1)!)));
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

List<String> _rootOptionLines() => File(
  _rootOptionsFile,
).readAsLinesSync().map((line) => line.trim()).toList();

bool _enabled(String name, List<String> lines) {
  if (!lines.contains('$name: error')) return false;
  if (_pureDiagnosticNames.contains(name)) return true;
  return lines.contains('$name: true');
}

void main() {
  group('banned tracker', () {
    test('parses a row for every table line', () {
      expect(_rows, isNotEmpty);
    });

    test('every regex rule has an enforced row', () {
      final registered = conventionRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_regexMechanism), registered);
    });

    test('every enforced plugin rule has a row and every row has a rule', () {
      expect(_rowIds(_pluginMechanism), _pluginRuleIds());
    });

    test('every lint row names rules the root options enable as errors', () {
      final lines = _rootOptionLines();
      final named = _lintRowNames();
      final missing = named.where((name) => !_enabled(name, lines));
      expect(named, isNotEmpty);
      expect(missing, isEmpty);
    });

    test('every lint row names a check', () {
      final silent = _lintRows()
          .where((row) => !_lintNames.hasMatch(row.alternative))
          .map((row) => row.id)
          .toList();
      expect(silent, isEmpty);
    });

    test('a pure diagnostic has no lint rule of its own', () {
      final lines = _rootOptionLines();
      final stale = _pureDiagnosticNames
          .where((name) => lines.contains('$name: true'))
          .toList();
      expect(stale, isEmpty);
    });

    test('every git rule has an enforced row and every row has a rule', () {
      final registered = gitRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_gitMechanism), registered);
    });

    test('every pubspec rule has an enforced row and every row has a rule', () {
      final registered = pubspecRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_pubspecMechanism), registered);
    });

    test('every graph rule has an enforced row and every row has a rule', () {
      final registered = graphRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_graphMechanism), registered);
    });

    test('every config rule has an enforced row and every row has a rule', () {
      final registered = lintConfigRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_configMechanism), registered);
    });

    test('every hygiene rule has an enforced row and every row has a rule', () {
      final registered = {for (final rule in hygieneRules) rule.id};
      expect(_rowIds(_hygieneMechanism), registered);
    });

    test('every CI rule has a row and its workflow reports it', () {
      expect(_rowIds(_ciMechanism), ciRules.map((rule) => rule.id).toSet());
      for (final rule in ciRules) {
        final workflow = File('$_repoRoot/${rule.workflow}').readAsStringSync();
        final message = '[${rule.id}] ${rule.banned}; ${rule.alternative}';
        expect(workflow, contains(message), reason: rule.id);
      }
    });

    test('every row names a known mechanism', () {
      final known = {
        _regexMechanism,
        _pluginMechanism,
        _lintMechanism,
        _gitMechanism,
        _pubspecMechanism,
        _graphMechanism,
        _configMechanism,
        _hygieneMechanism,
        _ciMechanism,
      };
      final unknown = _rows.where((row) => !known.contains(row.mechanism));
      expect(unknown.map((row) => row.id), isEmpty);
    });

    test('the row text matches the failure message', () {
      final byId = {for (final rule in conventionRules) rule.id: rule};
      final mismatched = _rows
          .where((row) => row.mechanism == _regexMechanism)
          .where((row) {
            final rule = byId[row.id];
            return rule?.alternative != row.alternative ||
                rule?.banned != row.banned;
          });
      expect(mismatched.map((row) => row.id), isEmpty);
    });

    test('the git row text matches the failure message', () {
      final byId = {for (final rule in gitRules) rule.id: rule};
      final mismatched = _rows
          .where((row) => row.mechanism == _gitMechanism)
          .where((row) {
            final rule = byId[row.id];
            return rule?.alternative != row.alternative ||
                rule?.banned != row.banned;
          });
      expect(mismatched.map((row) => row.id), isEmpty);
    });

    test(
      'the pubspec, graph and config row text matches the failure message',
      () {
        final texts = {
          for (final rule in pubspecRules)
            rule.id: (rule.banned, rule.alternative),
          for (final rule in graphRules)
            rule.id: (rule.banned, rule.alternative),
          for (final rule in lintConfigRules)
            rule.id: (rule.banned, rule.alternative),
          for (final rule in [...hygieneRules, ...ciRules])
            rule.id: (rule.banned, rule.alternative),
        };
        final mismatched = _rows
            .where(
              (row) =>
                  row.mechanism == _pubspecMechanism ||
                  row.mechanism == _graphMechanism ||
                  row.mechanism == _configMechanism ||
                  row.mechanism == _hygieneMechanism ||
                  row.mechanism == _ciMechanism,
            )
            .where((row) => texts[row.id] != (row.banned, row.alternative));
        expect(mismatched.map((row) => row.id), isEmpty);
      },
    );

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

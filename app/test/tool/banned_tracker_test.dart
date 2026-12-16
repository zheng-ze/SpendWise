import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/convention_rules.dart';

const _trackerFile = '../docs/BANNED.md';
const _pluginRulesDirectory = '../packages/spendwise_lints/lib/src/rules';
const _sourceRoots = [
  'lib',
  '../packages/domain/lib',
  '../packages/analysis/lib',
  '../packages/ocr/lib',
];
const _packagesDirectory = '../packages';
const _pluginPackage = 'spendwise_lints';
const _optionsFile = 'analysis_options.yaml';
const _regexMechanism = 'regex';
const _pluginMechanism = 'plugin';
const _enforcedStatus = 'enforced';
const _columnCount = 7;
const _separator = '|';

final _pluginRuleName = RegExp(r"LintCode\(\s*'([a-z_]+)'");

class _Row {
  _Row(List<String> cells)
    : id = cells[0],
      alternative = cells[2],
      mechanism = cells[3],
      status = cells[6];

  final String id;
  final String alternative;
  final String mechanism;
  final String status;
}

List<_Row> _rows() {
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

Set<String> _rowIds(String mechanism) => _rows()
    .where((row) => row.mechanism == mechanism && row.status == _enforcedStatus)
    .map((row) => row.id)
    .toSet();

Set<String> _pluginRuleIds() {
  final directory = Directory(_pluginRulesDirectory);
  if (!directory.existsSync()) return {};
  final ids = <String>{};
  for (final file in directory.listSync().whereType<File>()) {
    final matches = _pluginRuleName.allMatches(file.readAsStringSync());
    ids.addAll(matches.map((match) => match.group(1)!));
  }
  return ids;
}

List<File> _packageOptions() {
  final packages = Directory(_packagesDirectory)
      .listSync()
      .whereType<Directory>();
  final options = [
    File(_optionsFile),
    for (final package in packages)
      if (!package.path.endsWith(_pluginPackage))
        File('${package.path}/$_optionsFile'),
  ];
  return options.where((file) => file.existsSync()).toList();
}

String _sourceText() {
  final buffer = StringBuffer();
  for (final root in _sourceRoots) {
    final files = Directory(root).listSync(recursive: true).whereType<File>();
    for (final file in files.where((f) => f.path.endsWith(dartExtension))) {
      buffer.writeln(file.readAsStringSync());
    }
  }
  return buffer.toString();
}

void main() {
  group('banned tracker', () {
    test('parses a row for every table line', () {
      expect(_rows(), isNotEmpty);
    });

    test('every regex rule has an enforced row', () {
      final registered = conventionRules.map((rule) => rule.id).toSet();
      expect(_rowIds(_regexMechanism), registered);
    });

    test('every enforced plugin rule has a row and every row has a rule', () {
      expect(_rowIds(_pluginMechanism), _pluginRuleIds());
    });

    test('every row names a known mechanism', () {
      final known = {_regexMechanism, _pluginMechanism};
      final unknown = _rows().where((row) => !known.contains(row.mechanism));
      expect(unknown.map((row) => row.id), isEmpty);
    });

    test('the row alternative matches the failure message', () {
      final alternatives = {
        for (final rule in conventionRules) rule.id: rule.alternative,
      };
      final mismatched = _rows()
          .where((row) => row.mechanism == _regexMechanism)
          .where((row) => alternatives[row.id] != row.alternative);
      expect(mismatched.map((row) => row.id), isEmpty);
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
      expect(_packageOptions(), hasLength(5));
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

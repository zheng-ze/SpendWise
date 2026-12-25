import 'dart:convert';
import 'dart:io';

import 'findings.dart';
import 'git_changed.dart';
import 'hygiene_rules.dart';
import 'pubspec_rules.dart';
import 'repo_packages.dart';

const dependencyRegistryPath = 'docs/DEPENDENCIES.md';

const _permissiveLicences = {
  'MIT',
  'BSD-2-Clause',
  'BSD-3-Clause',
  'Apache-2.0',
  'Zlib',
  'OFL-1.1',
};
const _columnCount = 4;
const _headerName = 'Package';
final _separatorCell = RegExp(r'^:?-+:?$');

typedef _Row = ({List<String> cells, int line});

typedef _Use = ({String name, String path, int line});

List<Finding> dependencyRegistryFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
  required bool staged,
  String? group,
}) {
  if (group != null && group != hygieneGroup) return const [];
  final registryEdited =
      selected == null || selected.contains(dependencyRegistryPath);
  final pubspecEdited =
      registryEdited ||
      packages.any((package) => selected.contains(package.pubspecPath));
  final indexed = staged ? stagedRegularFiles() : null;
  String? read(String path) =>
      indexed == null ? _diskText(path) : _stagedText(path, indexed);
  final uses = _hostedUses(packages, read);
  final rows = _rows(read(dependencyRegistryPath) ?? '');
  final recorded = {for (final row in rows) row.cells.first};
  final declared = {for (final use in uses) use.name};
  final seen = <String>{};
  return [
    for (final use in uses)
      if (!recorded.contains(use.name) &&
          (registryEdited || selected.contains(use.path)))
        dependencyRegistryRule.at(use.path, use.line),
    for (final row in rows)
      if (_isReported(
        row,
        declared: declared,
        repeated: !seen.add(row.cells.first),
        registryEdited: registryEdited,
        pubspecEdited: pubspecEdited,
      ))
        dependencyRegistryRule.at(dependencyRegistryPath, row.line),
  ];
}

bool _isReported(
  _Row row, {
  required Set<String> declared,
  required bool repeated,
  required bool registryEdited,
  required bool pubspecEdited,
}) {
  final stale = !declared.contains(row.cells.first);
  if (stale && pubspecEdited) return true;
  return registryEdited && (repeated || !_isComplete(row));
}

String? _diskText(String path) {
  final file = File(path);
  return file.existsSync() ? file.readAsStringSync() : null;
}

String? _stagedText(String path, Set<String> indexed) =>
    indexed.contains(path) ? utf8.decode(stagedBytes(path)) : null;

List<_Use> _hostedUses(
  List<RepoPackage> packages,
  String? Function(String path) read,
) => [
  for (final package in packages)
    for (final entry in parsePubspec(read(package.pubspecPath) ?? ''))
      if (entry.isHosted)
        (name: entry.name, path: package.pubspecPath, line: entry.line),
];

List<_Row> _rows(String text) {
  final lines = const LineSplitter().convert(text);
  return [
    for (var i = 0; i < lines.length; i++)
      if (lines[i].startsWith('|')) (cells: _cells(lines[i]), line: i + 1),
  ].where(_isData).toList();
}

List<String> _cells(String line) {
  final parts = line.split('|').map((cell) => cell.trim()).toList();
  return parts.sublist(1, parts.length - 1);
}

bool _isData(_Row row) {
  final name = row.cells.firstOrNull;
  if (name == null) return false;
  return name != _headerName && !_separatorCell.hasMatch(name);
}

bool _isComplete(_Row row) =>
    row.cells.length == _columnCount &&
    row.cells.every((cell) => cell.isNotEmpty) &&
    _permissiveLicences.contains(row.cells.last);

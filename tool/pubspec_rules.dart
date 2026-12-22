import 'dart:io';

import 'package:yaml/yaml.dart';

import 'findings.dart';
import 'repo_packages.dart';

const _devDependenciesSection = 'dev_dependencies';
const overridesSection = 'dependency_overrides';
const Set<String> _dependencySections = {
  'dependencies',
  _devDependenciesSection,
  overridesSection,
};
const _bannedDependencies = {
  'bloc',
  'flutter_bloc',
  'freezed',
  'get_it',
  'provider',
  'mockito',
  'hive',
};
const _testSupportPackage = 'test_support';
const _flutterPackage = 'flutter';
const _anyVersion = 'any';
const _sdkKey = 'sdk';
const _versionKey = 'version';
const _gitKey = 'git';

class PubspecEntry {
  PubspecEntry({
    required this.section,
    required this.name,
    required this.line,
    required this.value,
    required this.source,
  });

  final String section;
  final String name;
  final int line;
  final String value;
  final Map<String, Object?> source;

  bool get isFlutterSdk =>
      name == _flutterPackage || source[_sdkKey] == _flutterPackage;
}

class PubspecRule extends RepoRule {
  const PubspecRule({
    required super.id,
    required super.group,
    required super.banned,
    required super.alternative,
    required this.isViolation,
    this.include = const [],
  });

  final bool Function(PubspecEntry entry) isViolation;
  final List<String> include;

  bool appliesTo(String path) =>
      include.isEmpty || include.any(path.startsWith);
}

List<PubspecEntry> parsePubspec(String text) {
  final root = loadYamlNode(text);
  if (root is! YamlMap) return const [];
  final entries = <PubspecEntry>[];
  for (final section in _dependencySections) {
    final declared = root[section];
    if (declared is! YamlMap) continue;
    for (final node in declared.nodes.entries) {
      final key = node.key as YamlScalar;
      entries.add(_entryFor(section, key, node.value));
    }
  }
  return entries;
}

PubspecEntry _entryFor(String section, YamlScalar key, YamlNode value) {
  final source = value is YamlMap
      ? {for (final item in value.entries) '${item.key}': item.value}
      : const <String, Object?>{};
  return PubspecEntry(
    section: section,
    name: '${key.value}',
    line: key.span.start.line + 1,
    value: value is YamlScalar ? '${value.value}' : '',
    source: source,
  );
}

const _designPackages = ['material_ui', 'cupertino_ui'];

bool _isFlutterDependency(PubspecEntry entry) =>
    entry.isFlutterSdk ||
    _designPackages.contains(entry.name) ||
    entry.name.startsWith('${_flutterPackage}_');

bool _isLoosePin(PubspecEntry entry) =>
    entry.section == overridesSection ||
    entry.value == _anyVersion ||
    entry.source[_versionKey] == _anyVersion ||
    entry.source.containsKey(_gitKey);

const pubspecRules = <PubspecRule>[
  PubspecRule(
    id: 'BOUND-9',
    group: boundariesGroup,
    banned:
        'bloc, flutter_bloc, freezed, get_it, provider, mockito or hive in a pubspec.yaml',
    alternative: 'use the stack in .agents/rules/code-quality.md',
    isViolation: _isBannedDependency,
  ),
  PubspecRule(
    id: 'BOUND-10',
    group: boundariesGroup,
    banned: 'Flutter dependency in the domain or analysis pubspec.yaml',
    alternative: 'keep them pure Dart',
    isViolation: _isFlutterDependency,
    include: ['packages/domain/', 'packages/analysis/'],
  ),
  PubspecRule(
    id: 'BOUND-19',
    group: boundariesGroup,
    banned: 'test_support outside dev_dependencies',
    alternative: 'declare test_support under dev_dependencies',
    isViolation: _isTestSupportOutsideDev,
  ),
  PubspecRule(
    id: 'BOUND-20',
    group: boundariesGroup,
    banned:
        'an any version, a git source or dependency_overrides in a pubspec.yaml',
    alternative:
        'pin a version range from pub.dev and fix the conflict instead of overriding it',
    isViolation: _isLoosePin,
  ),
];

bool _isBannedDependency(PubspecEntry entry) =>
    _bannedDependencies.contains(entry.name);

bool _isTestSupportOutsideDev(PubspecEntry entry) =>
    entry.name == _testSupportPackage &&
    entry.section != _devDependenciesSection;

List<Finding> pubspecFindings(List<String> pubspecPaths, {String? group}) {
  final findings = <Finding>[];
  for (final path in pubspecPaths) {
    final entries = parsePubspec(File(path).readAsStringSync());
    for (final rule in pubspecRules) {
      if (group != null && rule.group != group) continue;
      if (!rule.appliesTo(path)) continue;
      for (final entry in entries.where(rule.isViolation)) {
        findings.add(rule.at(path, entry.line));
      }
    }
  }
  return findings;
}

List<String> pubspecPathsIn(
  List<RepoPackage> packages,
  Set<String>? selected,
) => [
  for (final package in packages)
    if (selected == null || selected.contains(package.pubspecPath))
      package.pubspecPath,
]..sort();

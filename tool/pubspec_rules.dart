import 'dart:io';

import 'findings.dart';
import 'repo_packages.dart';

const _devDependenciesSection = 'dev_dependencies';
const overridesSection = 'dependency_overrides';
const _dependencySections = {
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
const _flutterSdkLine = 'sdk: flutter';
const _anyVersion = 'any';
const _gitKey = 'git:';
final _topLevelKey = RegExp(r'^([A-Za-z_]+):');
final _entryKey = RegExp(r'^  ([A-Za-z0-9_]+):\s*(.*)$');
final _nestedLine = RegExp(r'^\s{4,}\S');
final _trailingComment = RegExp(r'\s+#.*$');
final _quotes = RegExp('[\'"]');

class PubspecEntry {
  PubspecEntry({
    required this.section,
    required this.name,
    required this.line,
    required this.value,
  });

  final String section;
  final String name;
  final int line;
  final String value;
  final List<String> body = [];

  bool get isFlutterSdk =>
      name == _flutterPackage || body.contains(_flutterSdkLine);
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

List<PubspecEntry> parsePubspec(List<String> lines) {
  final entries = <PubspecEntry>[];
  var section = '';
  PubspecEntry? current;
  for (var i = 0; i < lines.length; i++) {
    final text = lines[i].replaceFirst(_trailingComment, '');
    final top = _topLevelKey.firstMatch(text);
    final entry = _entryKey.firstMatch(text);
    if (top != null) {
      section = top.group(1)!;
      current = null;
    } else if (entry != null && _dependencySections.contains(section)) {
      current = PubspecEntry(
        section: section,
        name: entry.group(1)!,
        line: i + 1,
        value: entry.group(2)!.replaceAll(_quotes, '').trim(),
      );
      entries.add(current);
    } else if (_nestedLine.hasMatch(text)) {
      current?.body.add(text.trim());
    }
  }
  return entries;
}

bool _isFlutterDependency(PubspecEntry entry) =>
    entry.isFlutterSdk || entry.name.startsWith('${_flutterPackage}_');

bool _isLoosePin(PubspecEntry entry) =>
    entry.section == overridesSection ||
    [entry.value, ...entry.body].any(_isAnyOrGit);

bool _isAnyOrGit(String text) =>
    text == _anyVersion ||
    text == 'version: $_anyVersion' ||
    text.startsWith(_gitKey);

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
    final entries = parsePubspec(File(path).readAsLinesSync());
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

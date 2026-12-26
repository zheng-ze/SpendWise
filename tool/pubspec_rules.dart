import 'package:yaml/yaml.dart';

import 'effective_lints.dart';
import 'findings.dart';
import 'repo_files.dart';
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
const _pathKey = 'path';
const _hostedKey = 'hosted';
const _urlKey = 'url';
const _publicRegistry = 'https://pub.dev';
const _workspaceKey = 'workspace';
const sharedLintPackage = 'very_good_analysis';
final _caretVersion = RegExp(r'^\^\d+\.\d+\.\d+([-+][0-9A-Za-z.+-]+)?$');

class PubspecEntry {
  PubspecEntry({
    required this.section,
    required this.name,
    required this.line,
    required this.value,
    required this.source,
    required this.isForeignSource,
  });

  final String section;
  final String name;
  final int line;
  final String value;
  final Map<String, Object?> source;

  final bool isForeignSource;

  bool get isHosted =>
      section != overridesSection &&
      !source.containsKey(_sdkKey) &&
      !source.containsKey(_pathKey) &&
      !source.containsKey(_gitKey);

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

List<PubspecEntry> parsePubspec(
  String text, {
  String directory = '',
  Set<String> packagePaths = const {},
}) {
  final root = loadYamlNode(text);
  if (root is! YamlMap) return const [];
  final entries = <PubspecEntry>[];
  for (final section in _dependencySections) {
    final declared = root[section];
    if (declared is! YamlMap) continue;
    for (final node in declared.nodes.entries) {
      final key = node.key as YamlScalar;
      final entry = _entryFor(
        section,
        key,
        node.value,
        directory: directory,
        packagePaths: packagePaths,
      );
      entries.add(entry);
    }
  }
  return entries;
}

PubspecEntry _entryFor(
  String section,
  YamlScalar key,
  YamlNode value, {
  required String directory,
  required Set<String> packagePaths,
}) {
  final source = value is YamlMap
      ? {for (final item in value.entries) '${item.key}': item.value}
      : const <String, Object?>{};
  return PubspecEntry(
    section: section,
    name: '${key.value}',
    line: key.span.start.line + 1,
    value: value is YamlScalar ? '${value.value}' : '',
    source: source,
    isForeignSource: _isForeign(source, directory, packagePaths),
  );
}

bool _isForeign(
  Map<String, Object?> source,
  String directory,
  Set<String> packagePaths,
) {
  if (source.containsKey(_hostedKey)) {
    return !_isPublicRegistry(source[_hostedKey]);
  }
  final path = source[_pathKey];
  if (path == null) return false;
  return !packagePaths.contains(normalizePath('$directory$path'));
}

bool _isPublicRegistry(Object? hosted) {
  final url = hosted is YamlMap ? hosted[_urlKey] : hosted;
  return '$url'.replaceFirst(RegExp(r'/$'), '') == _publicRegistry;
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
  PubspecRule(
    id: 'HYG-2',
    group: hygieneGroup,
    banned: 'a hosted dependency without a caret constraint',
    alternative: 'use a caret constraint such as ^1.2.3',
    isViolation: _isUncaretted,
  ),
  PubspecRule(
    id: 'HYG-3',
    group: hygieneGroup,
    banned: 'a path dependency outside the monorepo or a custom registry',
    alternative: 'use a package in tool/packages.txt or a pub.dev version',
    isViolation: _isForeignSource,
  ),
];

bool _isUncaretted(PubspecEntry entry) {
  if (!entry.isHosted || entry.name == sharedLintPackage) return false;
  final version = entry.source[_versionKey]?.toString() ?? entry.value;
  return version != _anyVersion && !_caretVersion.hasMatch(version);
}

bool _isForeignSource(PubspecEntry entry) =>
    entry.section != overridesSection && entry.isForeignSource;

bool _isBannedDependency(PubspecEntry entry) =>
    _bannedDependencies.contains(entry.name);

bool _isTestSupportOutsideDev(PubspecEntry entry) =>
    entry.name == _testSupportPackage &&
    entry.section != _devDependenciesSection;

List<Finding> pubspecFindings(
  List<RepoPackage> packages,
  Set<String>? selected, {
  required RepoFiles files,
  String? group,
}) {
  final findings = <Finding>[];
  final packagePaths = {for (final package in packages) package.path};
  final paths = _checkedPubspecs(packages, selected, files);
  for (final path in paths) {
    final entries = parsePubspec(
      files.read(path) ?? '',
      directory: path.substring(0, path.lastIndexOf('/') + 1),
      packagePaths: packagePaths,
    );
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

List<String> _checkedPubspecs(
  List<RepoPackage> packages,
  Set<String>? selected,
  RepoFiles files,
) {
  final paths = {
    pubspecFileName,
    for (final member in _workspaceMembers(files)) '$member/$pubspecFileName',
    for (final package in packages) package.pubspecPath,
  };
  return [
    for (final path in paths)
      if (selected == null || selected.contains(path)) path,
  ]..sort();
}

List<String> _workspaceMembers(RepoFiles files) {
  final members = yamlMapOf(files.read(pubspecFileName) ?? '')[_workspaceKey];
  return members is YamlList ? [for (final member in members) '$member'] : [];
}

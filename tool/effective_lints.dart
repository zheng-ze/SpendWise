import 'dart:io';

import 'package:yaml/yaml.dart';

const _packageConfigPath = 'tool/.dart_tool/package_config.json';
const _packageScheme = 'package';
const _silencingSeverities = {'ignore', 'false'};

typedef LintSet = ({
  Set<String> enabled,
  Set<String> disabled,
  Set<String> silenced,
  Set<String> strictModes,
  Set<String> looseModes,
});

const LintSet emptyLintSet = (
  enabled: {},
  disabled: {},
  silenced: {},
  strictModes: {},
  looseModes: {},
);

extension Enforced on LintSet {
  bool enforces(String name) =>
      enabled.contains(name) && !silenced.contains(name);
}

YamlMap yamlMapOf(String text) {
  final node = loadYaml(text);
  return node is YamlMap ? node : YamlMap();
}

YamlMap _section(YamlMap map, String key) {
  final node = map[key];
  return node is YamlMap ? node : YamlMap();
}

Map<String, bool> _ruleSettings(YamlMap options) {
  final rules = _section(options, 'linter')['rules'];
  if (rules is YamlList) return {for (final name in rules) '$name': true};
  if (rules is! YamlMap) return const {};
  return {for (final e in rules.entries) '${e.key}': e.value == true};
}

Map<String, bool> _severitySettings(YamlMap analyzer) => {
  for (final e in _section(analyzer, 'errors').entries)
    '${e.key}': _silencingSeverities.contains('${e.value}'.toLowerCase()),
};

Map<String, bool> _modeSettings(YamlMap analyzer) => {
  for (final e in _section(analyzer, 'language').entries)
    '${e.key}': e.value == true,
};

Set<String> _merged(
  Set<String> base,
  Map<String, bool> settings, {
  required bool member,
}) => {
  ...base.where((name) => !settings.containsKey(name)),
  for (final e in settings.entries)
    if (e.value == member) e.key,
};

LintSet applyOptions(LintSet base, YamlMap options) {
  final rules = _ruleSettings(options);
  final analyzer = _section(options, 'analyzer');
  final modes = _modeSettings(analyzer);
  final severities = _severitySettings(analyzer);
  return (
    enabled: _merged(base.enabled, rules, member: true),
    disabled: _merged(base.disabled, rules, member: false),
    silenced: _merged(base.silenced, severities, member: true),
    strictModes: _merged(base.strictModes, modes, member: true),
    looseModes: _merged(base.looseModes, modes, member: false),
  );
}

Uri? _packageLibrary(String name, String repoRoot) {
  final config = File('$repoRoot/$_packageConfigPath').absolute;
  if (!config.existsSync()) return null;
  final packages = yamlMapOf(config.readAsStringSync())['packages'];
  if (packages is! YamlList) return null;
  for (final package in packages.whereType<YamlMap>()) {
    if (package['name'] != name) continue;
    final root = config.uri.resolve('${package['rootUri']}/');
    return root.resolve('${package['packageUri']}');
  }
  return null;
}

LintSet? _includedSet(Object? include, Uri from, String repoRoot) {
  if (include is! String) return emptyLintSet;
  final uri = Uri.parse(include);
  if (!uri.isScheme(_packageScheme)) {
    return _setAt(from.resolveUri(uri), repoRoot);
  }
  final library = _packageLibrary(uri.pathSegments.first, repoRoot);
  final path = uri.pathSegments.skip(1).join('/');
  return library == null ? null : _setAt(library.resolve(path), repoRoot);
}

LintSet? _setAt(Uri uri, String repoRoot) {
  final file = File.fromUri(uri);
  if (!file.existsSync()) return null;
  final options = yamlMapOf(file.readAsStringSync());
  final base = _includedSet(options['include'], uri, repoRoot);
  return base == null ? null : applyOptions(base, options);
}

LintSet? effectiveLintSet(YamlMap rootOptions, {String repoRoot = '.'}) {
  final from = Directory(repoRoot).absolute.uri;
  final base = _includedSet(rootOptions['include'], from, repoRoot);
  return base == null ? null : applyOptions(base, rootOptions);
}

import 'dart:convert';

import 'package:yaml/yaml.dart';

import 'findings.dart';
import 'pubspec_rules.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const lintsGroup = 'lints';
const _rootOptionsPath = 'analysis_options.yaml';
const _analyzeScriptPath = 'tool/analyze_changed.sh';
const _baseInclude = 'package:very_good_analysis/analysis_options.yaml';
const _includeKey = 'include';
const _analyzeCommand = 'dart analyze';
const _commentMarker = '#';
const _pluginName = 'spendwise_lints';
const _pluginPackage = 'packages/$_pluginName';
const _pluginsKey = 'plugins';
const _pathKey = 'path';
const _silencingSeverities = {'ignore', 'false'};
const _strictModes = ['strict-casts', 'strict-inference', 'strict-raw-types'];
const _allowedExcludes = {
  'build/**',
  'android/**',
  'ios/**',
  'windows/**',
  'macos/**',
  'linux/**',
};
const _allowedOptOuts = {
  'lines_longer_than_80_chars',
  'public_member_api_docs',
};
const _packageOverrideKeys = ['linter', 'formatter'];
const _packageAnalyzerKeys = ['errors', 'language'];
const _allowedPackageRules = {
  'packages/spendwise_lints': {'non_constant_identifier_names'},
};
const vettedLints = [
  'avoid_catching_errors',
  'avoid_slow_async_io',
  'avoid_void_async',
  'always_use_package_imports',
  'avoid_relative_lib_imports',
  'unnecessary_await_in_return',
  'unnecessary_null_checks',
  'use_named_constants',
  'avoid_redundant_argument_values',
  'avoid_types_on_closure_parameters',
  'unreachable_from_main',
  'use_full_hex_values_for_flutter_colors',
  'specify_nonobvious_property_types',
  'sized_box_shrink_expand',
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
const List<String> requiredLints = [
  ...vettedLints,
  'always_declare_return_types',
  'avoid_bool_literals_in_conditional_expressions',
  'avoid_catches_without_on_clauses',
  'avoid_double_and_int_checks',
  'avoid_dynamic_calls',
  'avoid_equals_and_hash_code_on_mutable_classes',
  'avoid_js_rounded_ints',
  'avoid_positional_boolean_parameters',
  'avoid_print',
  'avoid_type_to_string',
  'avoid_unnecessary_containers',
  'avoid_unused_constructor_parameters',
  'cancel_subscriptions',
  'close_sinks',
  'control_flow_in_finally',
  'deprecated_member_use_from_same_package',
  'directives_ordering',
  'depend_on_referenced_packages',
  'discarded_futures',
  'do_not_use_environment',
  'exhaustive_cases',
  'implementation_imports',
  'literal_only_boolean_expressions',
  'missing_whitespace_between_adjacent_strings',
  'no_adjacent_strings_in_list',
  'only_throw_errors',
  'prefer_const_declarations',
  'prefer_final_fields',
  'prefer_final_in_for_each',
  'prefer_final_locals',
  'prefer_single_quotes',
  'secure_pubspec_urls',
  'sort_child_properties_last',
  'sort_pub_dependencies',
  'throw_in_finally',
  'unawaited_futures',
  'unnecessary_lambdas',
  'unnecessary_statements',
  'use_build_context_synchronously',
  'use_colored_box',
  'use_decorated_box',
  'use_rethrow_when_possible',
  'use_string_buffers',
  'unrelated_type_equality_checks',
  'collection_methods_unrelated_type',
  'cast_nullable_to_non_nullable',
  'null_check_on_nullable_type_parameter',
  'parameter_assignments',
  'avoid_futureor_void',
  'hash_and_equals',
  'avoid_implementing_value_types',
  'test_types_in_equals',
];
final _exactVersion = RegExp(r'^\d+\.\d+\.\d+$');

const _infoRule = RepoRule(
  id: 'LINT-1',
  group: lintsGroup,
  banned: 'an analyze run that lets info-level lints pass',
  alternative: 'run dart analyze with --fatal-infos',
);
const _sharedRule = RepoRule(
  id: 'LINT-2',
  group: lintsGroup,
  banned: 'a package with its own lint list or without the analyzer plugin',
  alternative:
      'include only the shared root analysis_options.yaml and load '
      'spendwise_lints by its relative path',
);
const _vettedRule = RepoRule(
  id: 'LINT-3',
  group: lintsGroup,
  banned: 'a weakened or unpinned shared lint set',
  alternative: 'keep very_good_analysis pinned with every vetted lint enabled',
);
const _warningRule = RepoRule(
  id: 'LINT-4',
  group: lintsGroup,
  banned: 'an analyze run that lets warnings pass',
  alternative: 'run dart analyze with --fatal-warnings',
);

const List<RepoRule> lintConfigRules = [
  _infoRule,
  _sharedRule,
  _vettedRule,
  _warningRule,
];

class _Source {
  _Source(this.path, this.text);

  final String path;
  final String text;

  late final List<String> lines = const LineSplitter().convert(text);

  late final YamlMap yaml = _yamlMap(text);

  int lineOf(String needle) {
    final index = lines.indexWhere((line) => line.contains(needle));
    return index < 0 ? 1 : index + 1;
  }
}

YamlMap _yamlMap(String text) {
  final node = loadYaml(text);
  return node is YamlMap ? node : YamlMap();
}

List<Finding> lintConfigFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
  required RepoFiles files,
  String? group,
}) {
  if (group != null && group != lintsGroup) return const [];
  _Source? inScope(String path) {
    if (selected != null && !selected.contains(path)) return null;
    final text = files.read(path);
    return text == null ? null : _Source(path, text);
  }

  final checksPins =
      selected == null ||
      packages.any((package) => selected.contains(package.pubspecPath));
  final shared = checksPins ? _sharedVersion(packages, files) : null;
  return [
    if (inScope(_analyzeScriptPath) case final script?)
      ..._scriptFindings(script),
    if (inScope(_rootOptionsPath) case final root?) ..._rootFindings(root),
    for (final package in packages) ...[
      if (inScope('${package.path}/$_rootOptionsPath') case final options?)
        ..._packageFindings(package.path, options),
      ..._missingOptionsFindings(package, selected, files),
      if (checksPins) ..._pinFindings(package.pubspecPath, files, shared),
    ],
  ];
}

List<Finding> _missingOptionsFindings(
  RepoPackage package,
  Set<String>? selected,
  RepoFiles files,
) {
  final path = '${package.path}/$_rootOptionsPath';
  final exempt = package.path == _pluginPackage || files.read(path) != null;
  if (exempt) return const [];
  final inScope =
      selected == null ||
      selected.contains(path) ||
      selected.contains(package.pubspecPath);
  return inScope ? [_sharedRule.at(path, 1)] : const [];
}

List<Finding> _scriptFindings(_Source script) {
  final lines = script.lines;
  return [
    if (!lines.any(_runsAnalyze)) ...[
      _infoRule.at(script.path, 1),
      _warningRule.at(script.path, 1),
    ],
    for (var index = 0; index < lines.length; index++)
      if (_runsAnalyze(lines[index])) ..._flagFindings(lines[index], index + 1),
  ];
}

bool _runsAnalyze(String line) =>
    !line.trim().startsWith(_commentMarker) && line.contains(_analyzeCommand);

List<Finding> _flagFindings(String line, int number) => [
  if (!line.contains('--fatal-infos')) _infoRule.at(_analyzeScriptPath, number),
  if (!line.contains('--fatal-warnings'))
    _warningRule.at(_analyzeScriptPath, number),
];

List<Finding> _rootFindings(_Source source) {
  final root = source.yaml;
  final linter = root['linter'];
  final rules = linter is YamlMap ? linter['rules'] : null;
  final enabled = rules is YamlMap ? rules : YamlMap();
  final weakened = <String>{
    for (final name in requiredLints)
      if (enabled[name] != true) name,
    for (final entry in enabled.entries)
      if (entry.value == false && !_allowedOptOuts.contains(entry.key))
        '${entry.key}',
  };
  return [
    if (root[_includeKey] != _baseInclude) _vettedRule.at(source.path, 1),
    for (final name in weakened)
      _vettedRule.at(source.path, source.lineOf(name)),
    for (final name in _ignoredDiagnostics(root))
      _vettedRule.at(source.path, source.lineOf(name)),
    ..._excludeFindings(_vettedRule, source),
    ..._strictModeFindings(source),
  ];
}

List<Finding> _strictModeFindings(_Source source) {
  final analyzer = source.yaml['analyzer'];
  final language = analyzer is YamlMap ? analyzer['language'] : null;
  final modes = language is YamlMap ? language : YamlMap();
  return [
    for (final mode in _strictModes)
      if (modes[mode] != true) _vettedRule.at(source.path, source.lineOf(mode)),
  ];
}

Iterable<String> _ignoredDiagnostics(YamlMap root) {
  final analyzer = root['analyzer'];
  final errors = analyzer is YamlMap ? analyzer['errors'] : null;
  if (errors is! YamlMap) return const [];
  return [
    for (final entry in errors.entries)
      if (_silencingSeverities.contains('${entry.value}'.toLowerCase()))
        '${entry.key}',
  ];
}

List<Finding> _excludeFindings(RepoRule rule, _Source source) {
  final analyzer = source.yaml['analyzer'];
  final excludes = analyzer is YamlMap ? analyzer['exclude'] : null;
  if (excludes is! YamlList) return const [];
  return [
    for (final exclude in excludes)
      if (!_allowedExcludes.contains(exclude))
        rule.at(source.path, source.lineOf('$exclude')),
  ];
}

List<String> _analyzerOverrides(YamlMap options) {
  final analyzer = options['analyzer'];
  if (analyzer is! YamlMap) return const [];
  return [
    for (final key in _packageAnalyzerKeys)
      if (analyzer.containsKey(key)) key,
  ];
}

List<Finding> _packageFindings(String package, _Source source) {
  final path = source.path;
  final options = source.yaml;
  final depth = package.split('/').length;
  final expected = '${'../' * depth}$_rootOptionsPath';
  return [
    if (options[_includeKey] != expected) _sharedRule.at(path, 1),
    for (final key in _analyzerOverrides(options))
      _sharedRule.at(path, source.lineOf(key)),
    for (final key in _packageOverrideKeys)
      if (options.containsKey(key) &&
          !_isAllowedOverride(package, key, options))
        _sharedRule.at(path, source.lineOf(key)),
    ..._excludeFindings(_sharedRule, source),
    if (package != _pluginPackage) ..._pluginFindings(expected, source),
  ];
}

List<Finding> _pluginFindings(String include, _Source source) {
  final plugins = source.yaml[_pluginsKey];
  final entry = plugins is YamlMap ? plugins[_pluginName] : null;
  final expected = include.replaceFirst(_rootOptionsPath, _pluginPackage);
  final loads =
      entry is YamlMap && entry.length == 1 && entry[_pathKey] == expected;
  if (loads) return const [];
  return [_sharedRule.at(source.path, source.lineOf(_pluginsKey))];
}

bool _isAllowedOverride(String package, String key, YamlMap options) {
  if (key != 'linter') return false;
  final linter = options[key];
  final rules = linter is YamlMap ? linter['rules'] : null;
  final allowed = _allowedPackageRules[package] ?? const <String>{};
  return rules is YamlMap && rules.keys.every(allowed.contains);
}

PubspecEntry? _basePin(String path, RepoFiles files) => parsePubspec(
  files.read(path) ?? '',
).where((entry) => entry.name == sharedLintPackage).firstOrNull;

String? _sharedVersion(List<RepoPackage> packages, RepoFiles files) {
  final counts = <String, int>{};
  for (final package in packages) {
    final version = _basePin(package.pubspecPath, files)?.value;
    if (version == null || !_exactVersion.hasMatch(version)) continue;
    counts[version] = (counts[version] ?? 0) + 1;
  }
  if (counts.isEmpty) return null;
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

List<Finding> _pinFindings(String path, RepoFiles files, String? shared) {
  final entry = _basePin(path, files);
  if (entry != null && entry.value == shared) return const [];
  return [_vettedRule.at(path, entry?.line ?? 1)];
}

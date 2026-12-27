import 'dart:convert';
import 'dart:io';

import 'convention_rules.dart';
import 'dart_imports.dart';
import 'dependency_registry.dart';
import 'findings.dart';
import 'git_changed.dart';
import 'git_rules.dart';
import 'hygiene_rules.dart';
import 'import_graph.dart';
import 'knowledge_rules.dart';
import 'lint_config_rules.dart';
import 'pubspec_rules.dart';
import 'repo_files.dart';
import 'repo_packages.dart';
import 'repo_rules.dart';
import 'ui_layers.dart';

const _usage =
    'usage: dart tool/conventions.dart (--staged | --base <ref> | --all | <file>...) '
    '[--group <key>]';
const _usageExitCode = 2;
const _trackerPointer =
    'Banned patterns and their alternatives are listed in docs/BANNED.md.';

class _Options {
  _Options({
    required this.mode,
    required this.value,
    required this.files,
    required this.group,
  });

  final String? mode;
  final String? value;
  final List<String> files;
  final String? group;
}

_Options? _parse(List<String> arguments) {
  String? mode;
  String? value;
  String? group;
  final files = <String>[];
  for (var i = 0; i < arguments.length; i++) {
    final argument = arguments[i];
    if (argument == '--group' && i + 1 < arguments.length) {
      group = arguments[++i];
    } else if (argument == '--base' && i + 1 < arguments.length) {
      mode = argument;
      value = arguments[++i];
    } else if (argument == '--staged' || argument == '--all') {
      mode = argument;
    } else if (argument.startsWith('--')) {
      return null;
    } else {
      files.add(argument);
    }
  }
  if (mode == null && files.isEmpty) return null;
  return _Options(mode: mode, value: value, files: files, group: group);
}

List<String> _allFiles() => [
  for (final root in allDartRoots) ...walkFiles(Directory(root)),
];

List<String> _selectFiles(_Options options) {
  final mode = options.mode;
  if (mode == '--staged') return stagedFiles();
  if (mode == '--base') return filesChangedSince(options.value!);
  if (mode == '--all') return _allFiles();
  return options.files;
}

Map<String, List<String>> _sources(List<String> paths, RepoFiles files) => {
  for (final path in paths.where(isSource).toList()..sort())
    if (files.read(path) case final text?)
      path: const LineSplitter().convert(text),
};

List<Finding> _check(
  Map<String, List<String>> sources,
  List<ConventionRule> rules,
) {
  final found = <Finding>[];
  for (final MapEntry(key: path, value: lines) in sources.entries) {
    for (final rule in rules) {
      found.addAll(violationsIn(rule, path, lines));
    }
  }
  return found;
}

void main(List<String> arguments) {
  try {
    exitCode = _run(arguments);
  } on GitFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = gitFailureExitCode;
  }
}

int _run(List<String> arguments) {
  final options = _parse(arguments);
  if (options == null) {
    stderr.writeln(_usage);
    return _usageExitCode;
  }
  final selected = _selectFiles(options);
  final files = options.mode == '--staged' ? IndexFiles() : const DiskFiles();
  final sources = _sources(selected, files);
  final group = options.group;
  final rules = conventionRules
      .where((rule) => group == null || rule.group == group)
      .toList();
  if (rules.isEmpty && !_hasRepoRule(group)) {
    stderr.writeln('conventions: no rule in group "$group"');
    return _usageExitCode;
  }
  final violations = <Finding>[
    ..._check(sources, rules),
    ..._repoFindings(options, selected, files),
  ];
  if (violations.isEmpty) {
    stdout.writeln('conventions: ${sources.length} files follow the rules');
    return 0;
  }
  violations.forEach(stderr.writeln);
  stderr
    ..writeln('conventions: fix every violation in the files you edited.')
    ..writeln(_trackerPointer);
  return 1;
}

bool _hasRepoRule(String? group) =>
    group == null || repoRules.any((rule) => rule.group == group);

List<String> _changedPaths(_Options options, List<String> selected) =>
    switch (options.mode) {
      '--staged' => stagedFiles(includeDeleted: true),
      '--base' => filesChangedSince(options.value!, includeDeleted: true),
      _ => selected,
    };

List<Finding> _graphFindings({
  required List<RepoPackage> packages,
  required Set<String>? selected,
  required RepoFiles files,
}) {
  final graph = importGraph(packages, files);
  final withTests = importGraph(
    packages,
    files,
    directories: sourceDirectories,
  );
  return [
    ...cycleFindings(graph, selected: selected),
    ...uiReachFindings(graph, selected: selected),
    ...uiLayerFindings(withTests, selected: selected),
    ...uiTestLayerFindings(withTests, selected: selected),
    ...unusedDependencyFindings(
      packages: packages,
      selected: selected,
      files: files,
    ),
  ];
}

List<Finding> _repoFindings(
  _Options options,
  List<String> selected,
  RepoFiles files,
) {
  final mode = options.mode;
  final group = options.group;
  if (mode == null || !_hasRepoRule(group)) return const [];
  final packages = repoPackages(files.read);
  final scope = mode == '--all' ? null : {..._changedPaths(options, selected)};
  final graphInGroup =
      group == null || graphRules.any((rule) => rule.group == group);
  return [
    ...gitViolations(mode: mode, value: options.value, group: group),
    ...pubspecFindings(packages, scope, files: files, group: group),
    ...lintConfigFindings(
      packages: packages,
      selected: scope,
      files: files,
      group: group,
    ),
    ...hygieneFindings(selected: scope, files: files, group: group),
    ...knowledgeFindings(selected: scope, files: files, group: group),
    ...dependencyRegistryFindings(
      packages: packages,
      selected: scope,
      files: files,
      group: group,
    ),
    if (graphInGroup)
      ..._graphFindings(packages: packages, selected: scope, files: files),
  ];
}

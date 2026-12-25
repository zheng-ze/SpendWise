import 'dart:io';

import 'convention_rules.dart';
import 'dependency_registry.dart';
import 'git_changed.dart';
import 'git_rules.dart';
import 'hygiene_rules.dart';
import 'import_graph.dart';
import 'lint_config_rules.dart';
import 'pubspec_rules.dart';
import 'repo_packages.dart';

const _usage =
    'usage: dart tool/conventions.dart (--staged | --base <ref> | --all | <file>...) '
    '[--group <key>] [--print-files] [--repo-rules]';
const _usageExitCode = 2;

class _Options {
  _Options({
    required this.mode,
    required this.value,
    required this.files,
    required this.group,
    required this.printFiles,
    required this.repoRulesOnly,
  });

  final String? mode;
  final String? value;
  final List<String> files;
  final String? group;
  final bool printFiles;
  final bool repoRulesOnly;
}

_Options? _parse(List<String> arguments) {
  String? mode;
  String? value;
  String? group;
  var printFiles = false;
  var repoRulesOnly = false;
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
    } else if (argument == '--print-files') {
      printFiles = true;
    } else if (argument == '--repo-rules') {
      repoRulesOnly = true;
    } else if (argument.startsWith('--')) {
      return null;
    } else {
      files.add(argument);
    }
  }
  if (mode == null && files.isEmpty) return null;
  return _Options(
    mode: mode,
    value: value,
    files: files,
    group: group,
    printFiles: printFiles,
    repoRulesOnly: repoRulesOnly,
  );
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

bool _isCheckedSource(String path) => isSource(path) && File(path).existsSync();

List<Violation> _check(List<String> files, List<ConventionRule> rules) {
  final found = <Violation>[];
  for (final path in files) {
    final lines = File(path).readAsLinesSync();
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
  final files = selected.where(_isCheckedSource).toList()..sort();
  if (options.printFiles) {
    files.forEach(stdout.writeln);
    return 0;
  }
  final group = options.group;
  final rules = options.repoRulesOnly
      ? const <ConventionRule>[]
      : conventionRules
            .where((rule) => group == null || rule.group == group)
            .toList();
  if (rules.isEmpty && !_hasRepoRule(group) && !options.repoRulesOnly) {
    stderr.writeln('conventions: no rule in group "$group"');
    return _usageExitCode;
  }
  final violations = <String>[
    for (final violation in _check(files, rules)) '$violation',
    for (final finding in _repoFindings(options, selected)) '$finding',
  ];
  if (violations.isEmpty) {
    stdout.writeln('conventions: ${files.length} files follow the rules');
    return 0;
  }
  violations.forEach(stderr.writeln);
  stderr.writeln('conventions: fix every violation in the files you edited.');
  return 1;
}

bool _hasRepoRule(String? group) =>
    group == null ||
    hygieneRules.any((rule) => rule.group == group) ||
    graphRules.any((rule) => rule.group == group) ||
    gitRules.any((rule) => rule.group == group) ||
    pubspecRules.any((rule) => rule.group == group) ||
    lintConfigRules.any((rule) => rule.group == group);

List<String> _changedPaths(_Options options, List<String> selected) =>
    switch (options.mode) {
      '--staged' => stagedFiles(includeDeleted: true),
      '--base' => filesChangedSince(options.value!, includeDeleted: true),
      _ => selected,
    };

List<Object> _repoFindings(_Options options, List<String> selected) {
  final mode = options.mode;
  final group = options.group;
  if (mode == null || !_hasRepoRule(group)) return const [];
  final packages = repoPackages();
  final scope = mode == '--all' ? null : {..._changedPaths(options, selected)};
  final graphInGroup =
      group == null || graphRules.any((rule) => rule.group == group);
  return [
    ...gitViolations(mode: mode, value: options.value, group: group),
    ...pubspecFindings(packages, scope, group: group),
    ...lintConfigFindings(packages: packages, selected: scope, group: group),
    ...hygieneFindings(
      selected: scope,
      staged: mode == '--staged',
      group: group,
    ),
    ...dependencyRegistryFindings(
      packages: packages,
      selected: scope,
      staged: mode == '--staged',
      group: group,
    ),
    if (graphInGroup) ...cycleFindings(packages: packages, selected: scope),
    if (graphInGroup)
      ...unusedDependencyFindings(packages: packages, selected: scope),
  ];
}

import 'dart:io';

import 'convention_rules.dart';
import 'git_changed.dart';
import 'git_rules.dart';

const _usage =
    'usage: dart tool/conventions.dart (--staged | --base <ref> | --all | <file>...) '
    '[--group <key>] [--print-files] [--diff-rules]';
const _usageExitCode = 2;
const _skippedDirectories = {'build', '.dart_tool', 'coverage'};

class _Options {
  _Options({
    required this.mode,
    required this.value,
    required this.files,
    required this.group,
    required this.printFiles,
    required this.diffRulesOnly,
  });

  final String? mode;
  final String? value;
  final List<String> files;
  final String? group;
  final bool printFiles;
  final bool diffRulesOnly;
}

_Options? _parse(List<String> arguments) {
  String? mode;
  String? value;
  String? group;
  var printFiles = false;
  var diffRulesOnly = false;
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
    } else if (argument == '--diff-rules') {
      diffRulesOnly = true;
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
    diffRulesOnly: diffRulesOnly,
  );
}

List<String> _allFiles() {
  final found = <String>[];
  for (final root in allDartRoots) {
    final directory = Directory(root);
    if (!directory.existsSync()) continue;
    found.addAll(_walk(directory));
  }
  return found;
}

Iterable<String> _walk(Directory directory) sync* {
  for (final entity in directory.listSync()) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (entity is Directory && !_skippedDirectories.contains(name)) {
      yield* _walk(entity);
    } else if (entity is File) {
      yield entity.path;
    }
  }
}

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
  final selected = options.diffRulesOnly
      ? const <String>[]
      : _selectFiles(options);
  final files = selected.where(_isCheckedSource).toList()..sort();
  if (options.printFiles) {
    files.forEach(stdout.writeln);
    return 0;
  }
  final group = options.group;
  final rules = options.diffRulesOnly
      ? const <ConventionRule>[]
      : conventionRules
            .where((rule) => group == null || rule.group == group)
            .toList();
  final groupHasGitRule = gitRules.any((rule) => rule.group == group);
  if (rules.isEmpty && !groupHasGitRule && !options.diffRulesOnly) {
    stderr.writeln('conventions: no rule in group "$group"');
    return _usageExitCode;
  }
  final violations = <String>[
    for (final violation in _check(files, rules)) '$violation',
    for (final violation in gitViolations(
      mode: options.mode,
      value: options.value,
      group: group,
    ))
      '$violation',
  ];
  if (violations.isEmpty) {
    stdout.writeln('conventions: ${files.length} files follow the rules');
    return 0;
  }
  violations.forEach(stderr.writeln);
  stderr.writeln('conventions: fix every violation in the files you edited.');
  return 1;
}

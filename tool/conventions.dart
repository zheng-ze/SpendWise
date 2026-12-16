// Checks the regex banned-pattern rules in `convention_rules.dart` and names the rule id and the
// alternative for each violation. Edited-file modes leave legacy files alone; --all checks the tree.
//
// Run from the repository root:
//   dart tool/conventions.dart --staged | --base <ref> | --all | <file>...
//   Optional: --group <key> runs one group; --print-files lists the .dart files the mode selects.
import 'dart:io';

import 'convention_rules.dart';

const _usage =
    'usage: dart tool/conventions.dart (--staged | --base <ref> | --all | <file>...) '
    '[--group <key>] [--print-files]';
const _usageExitCode = 2;
const _scanRoots = ['app/lib', 'app/test', 'packages'];
const _skippedDirectories = {'build', '.dart_tool', 'coverage'};

class _Options {
  _Options(this.mode, this.value, this.files, this.group, this.printFiles);

  final String? mode;
  final String? value;
  final List<String> files;
  final String? group;
  final bool printFiles;
}

_Options? _parse(List<String> arguments) {
  String? mode;
  String? value;
  String? group;
  var printFiles = false;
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
    } else if (argument.startsWith('--')) {
      return null;
    } else {
      files.add(argument);
    }
  }
  if (mode == null && files.isEmpty) return null;
  return _Options(mode, value, files, group, printFiles);
}

String _git(List<String> arguments) {
  final result = Process.runSync('git', arguments);
  if (result.exitCode != 0) {
    stderr.writeln('git ${arguments.join(' ')} failed: ${result.stderr}');
    exit(1);
  }
  return result.stdout as String;
}

bool _isMerging() =>
    Process.runSync('git', [
      'rev-parse',
      '-q',
      '--verify',
      'MERGE_HEAD',
    ]).exitCode ==
    0;

List<String> _lines(String output) =>
    output.split('\n').where((line) => line.isNotEmpty).toList();

List<String> _stagedFiles() {
  const filter = '--diff-filter=ACMR';
  if (_isMerging()) {
    return _lines(
      _git(['diff', '--cached', '--name-only', filter, 'MERGE_HEAD']),
    );
  }
  return _lines(_git(['diff', '--cached', '--name-only', filter]));
}

List<String> _allFiles() {
  final found = <String>[];
  for (final root in _scanRoots) {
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
  if (mode == '--staged') return _stagedFiles();
  if (mode == '--base') {
    final range = '${options.value}...HEAD';
    return _lines(_git(['diff', '--name-only', '--diff-filter=ACMR', range]));
  }
  if (mode == '--all') return _allFiles();
  return options.files;
}

bool _isCheckedSource(String path) =>
    path.endsWith(dartExtension) &&
    !path.endsWith(generatedSuffix) &&
    File(path).existsSync();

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
  final options = _parse(arguments);
  if (options == null) {
    stderr.writeln(_usage);
    exit(_usageExitCode);
  }
  final files = _selectFiles(options).where(_isCheckedSource).toList()..sort();
  if (options.printFiles) {
    files.forEach(stdout.writeln);
    return;
  }
  final group = options.group;
  final rules = conventionRules
      .where((rule) => group == null || rule.group == group)
      .toList();
  if (rules.isEmpty) {
    stderr.writeln('conventions: no rule in group "$group"');
    exit(_usageExitCode);
  }
  final violations = _check(files, rules);
  if (violations.isEmpty) {
    stdout.writeln('conventions: ${files.length} files follow the rules');
    return;
  }
  violations.forEach(stderr.writeln);
  stderr.writeln('conventions: fix every violation in the files you edited.');
  exit(1);
}

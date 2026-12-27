import 'dart:io';

import 'ci_plan.dart';
import 'git_changed.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const _usage = 'usage: tool/test_changed.sh (--staged | --base <ref> | --all)';
const _usageExitCode = 2;
const _failureExitCode = 1;
const _dart = 'dart';
const _flutter = 'flutter';
const _testCommand = ['test', '--test-randomize-ordering-seed=random'];
const Set<String> _flutterPackages = {appPath, ocrPath};
const _toolPath = 'tool';
const _lintPluginPath = 'packages/spendwise_lints';

class Suite {
  const Suite(this.folder, this.executable, [this.files = const []]);

  final String folder;
  final String executable;
  final List<String> files;

  List<String> get arguments => [..._testCommand, ...files];

  String get title {
    final scope = files.isEmpty ? 'all tests' : '${files.length} test files';
    return '$folder: $executable test, $scope';
  }
}

typedef SuiteRunner = Future<int> Function(Suite suite);

String _executableFor(String package) =>
    _flutterPackages.contains(package) ? _flutter : _dart;

List<Suite> suitesFor(CiPlan plan) => [
  for (final package in testedPackages.where(plan.runsTests))
    Suite(package, _executableFor(package), plan.tests[package]!),
  if (plan.toolTests) const Suite(_toolPath, _dart),
  if (plan.lintPluginTests) const Suite(_lintPluginPath, _dart),
];

Set<String>? changedFor(List<String> arguments) => switch (arguments) {
  ['--all'] => null,
  ['--staged'] => {...stagedFiles(includeDeleted: true)},
  ['--base', final base] when base.isNotEmpty => {
    ...filesChangedSince(base, includeDeleted: true),
  },
  _ => throw const FormatException(_usage),
};

Future<int> runSuites(
  List<Suite> suites,
  SuiteRunner run, {
  required StringSink out,
  required StringSink errors,
}) async {
  if (suites.isEmpty) {
    out.writeln('test_changed: no tests selected');
    return 0;
  }
  out.writeln('test_changed: selected');
  for (final suite in suites) {
    out.writeln('  ${suite.title}');
    for (final file in suite.files) {
      out.writeln('    $file');
    }
  }
  final failed = <String>[];
  for (final suite in suites) {
    out.writeln('test_changed: running ${suite.title}');
    if (await run(suite) != 0) failed.add(suite.folder);
  }
  if (failed.isEmpty) {
    out.writeln('test_changed: every selected suite passed');
    return 0;
  }
  errors.writeln('test_changed: failed in ${failed.join(', ')}');
  return _failureExitCode;
}

Future<int> runProcess(Suite suite) async {
  await stdout.flush();
  final process = await Process.start(
    suite.executable,
    suite.arguments,
    workingDirectory: suite.folder,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  return code;
}

Future<int> _run(List<String> arguments) {
  final changed = changedFor(arguments);
  const files = DiskFiles();
  final packages = repoPackages(files.read);
  final plan = planFor(changed: changed, packages: packages, files: files);
  return runSuites(suitesFor(plan), runProcess, out: stdout, errors: stderr);
}

Future<void> main(List<String> arguments) async {
  try {
    exitCode = await _run(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    exitCode = _usageExitCode;
  } on GitFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = gitFailureExitCode;
  }
}

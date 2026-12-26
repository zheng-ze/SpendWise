import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'ci_rules.dart';
import 'dart_imports.dart';
import 'flow_shards.dart';
import 'git_changed.dart';
import 'integration_plan.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const _usage =
    'usage: dart tool/ci_plan.dart --workflow quality|integration|security '
    '[--base <ref>] [--summary <file>]';
const _usageExitCode = 2;
const _noPackagesExitCode = 1;
const _workflowFlag = '--workflow';
const _baseFlag = '--base';
const _summaryFlag = '--summary';
const Set<String> _flags = {_workflowFlag, _baseFlag, _summaryFlag};

const _appPath = 'app';
const _domainPath = 'packages/domain';
const _analysisPath = 'packages/analysis';
const _ocrPath = 'packages/ocr';
const List<String> _testedPackages = [
  _appPath,
  _domainPath,
  _analysisPath,
  _ocrPath,
];
const _testDirectory = 'test';
const _testSuffix = '_test.dart';
const _filesPerShard = 34;
const _maximumShards = 8;

final RegExp _pathDependency = RegExp(r'^\s+path:\s*(\S+)', multiLine: true);
final RegExp _buildRunner = RegExp(r'^\s+build_runner:', multiLine: true);

enum Workflow { quality, integration, security }

class CiPlan {
  const CiPlan({
    required this.reasons,
    required this.packages,
    required this.tests,
    required this.generatedCode,
    required this.toolTests,
    required this.lintPluginTests,
    required this.domainTests,
    required this.analysisTests,
    required this.appCoverage,
    required this.platforms,
    required this.arm64,
    required this.lockfileIntegrity,
  });

  final List<String> reasons;
  final List<String> packages;
  final Map<String, List<String>> tests;
  final bool generatedCode;
  final bool toolTests;
  final bool lintPluginTests;
  final bool domainTests;
  final bool analysisTests;
  final bool appCoverage;
  final Set<FlowPlatform> platforms;
  final bool arm64;
  final bool lockfileIntegrity;

  Map<String, String> outputs(Workflow workflow) => switch (workflow) {
    Workflow.quality => _qualityOutputs(),
    Workflow.integration => {
      'flows': '${platforms.isNotEmpty}',
      'flow-matrix': jsonEncode(_flowMatrix()),
      'arm64': '$arm64',
    },
    Workflow.security => {'lockfile-integrity': '$lockfileIntegrity'},
  };

  Map<String, String> _qualityOutputs() {
    final analyze = packages.isNotEmpty;
    final appTests = tests[_appPath]!;
    return {
      'format': '$analyze',
      'analyze': '$analyze',
      'generated-code': '$generatedCode',
      'hygiene': '${!analyze}',
      'tool-tests': '$toolTests',
      'lint-plugin-tests': '$lintPluginTests',
      'domain-tests': '$domainTests',
      'analysis-tests': '$analysisTests',
      'ocr-tests': '${tests[_ocrPath]!.isNotEmpty}',
      'app-tests': '${appTests.isNotEmpty}',
      'app-coverage': '$appCoverage',
      'packages': packages.join(' '),
      'domain-files': tests[_domainPath]!.join(' '),
      'analysis-files': tests[_analysisPath]!.join(' '),
      'ocr-files': tests[_ocrPath]!.join(' '),
      'app-shards': jsonEncode(_shards(appTests)),
    };
  }

  List<Map<String, Object>> _flowMatrix() => [
    for (final platform in FlowPlatform.values)
      if (platforms.contains(platform)) ..._flowJobs(platform),
  ];

  String summary(Workflow workflow) => [
    '### CI plan: ${workflow.name}',
    '',
    for (final reason in reasons) '- $reason',
    '',
    for (final MapEntry(:key, :value) in outputs(workflow).entries)
      '- `$key`: `$value`',
    '',
  ].join('\n');
}

List<Map<String, Object>> _shards(List<String> files) {
  if (files.isEmpty) return const [];
  final count = min((files.length / _filesPerShard).ceil(), _maximumShards);
  return [
    for (var index = 0; index < count; index++)
      {'index': index, 'files': _dealt(files, index, count).join(' ')},
  ];
}

Iterable<String> _dealt(List<String> files, int index, int count) sync* {
  for (var i = index; i < files.length; i += count) {
    yield files[i];
  }
}

List<Map<String, Object>> _flowJobs(FlowPlatform platform) {
  final (name, runner, wrapper) = switch (platform) {
    FlowPlatform.ios => ('iOS', 'macos-26', ''),
    FlowPlatform.android => ('Android', 'ubuntu-24.04', ''),
    FlowPlatform.macos => ('macOS', 'macos-26', ''),
    FlowPlatform.linux => (
      'Linux',
      'ubuntu-24.04',
      'xvfb-run --auto-servernum',
    ),
    FlowPlatform.windows => ('Windows', 'windows-2022', ''),
  };
  return [
    for (final (index, groups) in flowShards(platform).indexed)
      {
        'platform': platform.name,
        'name': name,
        'runner': runner,
        'wrapper': wrapper,
        'shard': index + 1,
        'groups': groups.join(','),
      },
  ];
}

class _Change {
  const _Change({required this.path, required this.rule, this.package});

  final String path;
  final PathRule rule;
  final String? package;
}

List<_Change> _classify(Set<String> changed, List<RepoPackage> packages) {
  final roots = [for (final package in packages) package.path];
  return [
    for (final path in changed.toList()..sort())
      _Change(
        path: path,
        rule: ruleFor(path, roots),
        package: owningPackage(path, roots),
      ),
  ];
}

Map<String, List<String>> _testFiles(RepoFiles files) => {
  for (final package in _testedPackages)
    package: [
      ...files
          .under('$package/$_testDirectory')
          .where((path) => path.endsWith(_testSuffix)),
    ]..sort(),
};

Set<String> _pathDependencies(RepoPackage package, RepoFiles files) {
  final pubspec = files.read(package.pubspecPath) ?? '';
  return {
    for (final match in _pathDependency.allMatches(pubspec))
      normalizePath('${package.path}/${match.group(1)}'),
  };
}

List<String> _affectedPackages(
  Set<String> changed,
  List<RepoPackage> packages,
  RepoFiles files,
) {
  final graph = {
    for (final package in packages)
      package.path: _pathDependencies(package, files),
  };
  final affected = dependentsOf(changed, graph);
  return [
    for (final package in packages)
      if (affected.contains(package.path)) package.path,
  ];
}

Set<String> _selectedTests(
  List<_Change> changes,
  Map<String, List<String>> testFiles,
  Set<String> reached,
) => {
  ...reached,
  for (final change in changes) ...change.rule.mappedTests,
  for (final change in changes)
    if (change.rule.testsWholePackage) ...?testFiles[change.package],
};

Set<FlowPlatform> _platforms(
  List<_Change> changes,
  Map<String, Set<String>> graph,
) {
  final candidates = {
    for (final change in changes)
      if (change.rule.flowsWhenReached.isNotEmpty) change.path,
  };
  final reachesFlows = dependentsOf(
    candidates,
    graph,
  ).any(flowEntryPoints.contains);
  return {
    for (final change in changes) ...change.rule.flows,
    if (reachesFlows)
      for (final change in changes) ...change.rule.flowsWhenReached,
  };
}

bool _editsLibrary(List<_Change> changes, String package) => changes.any(
  (change) =>
      change.path.startsWith('$package/lib/') &&
      change.path.endsWith(dartExtension),
);

CiPlan _completePlan({
  required List<String> reasons,
  required List<RepoPackage> packages,
  required RepoFiles files,
  required Set<FlowPlatform> platforms,
  required bool appCoverage,
  required bool arm64,
  required bool lockfileIntegrity,
}) {
  final paths = [for (final package in packages) package.path];
  return CiPlan(
    reasons: reasons,
    packages: paths,
    tests: _relativeTests(_testFiles(files), null),
    generatedCode: _generatesCode(paths, files),
    toolTests: true,
    lintPluginTests: true,
    domainTests: true,
    analysisTests: true,
    appCoverage: appCoverage,
    platforms: platforms,
    arm64: arm64,
    lockfileIntegrity: lockfileIntegrity,
  );
}

Map<String, List<String>> _relativeTests(
  Map<String, List<String>> testFiles,
  Set<String>? selected,
) => {
  for (final MapEntry(key: package, value: paths) in testFiles.entries)
    package: [
      for (final path in paths)
        if (selected == null || selected.contains(path))
          path.substring(package.length + 1),
    ],
};

bool _generatesCode(List<String> packages, RepoFiles files) => packages.any(
  (package) =>
      _buildRunner.hasMatch(files.read('$package/$pubspecFileName') ?? ''),
);

CiPlan planFor({
  required Set<String>? changed,
  required List<RepoPackage> packages,
  required RepoFiles files,
}) {
  if (changed == null) {
    return _completePlan(
      reasons: const ['no base to compare with, so everything runs'],
      packages: packages,
      files: files,
      platforms: allPlatforms,
      appCoverage: false,
      arm64: true,
      lockfileIntegrity: true,
    );
  }
  final changes = _classify(changed, packages);
  final graph = changes.any((change) => change.rule.followsImports)
      ? dependencyGraph(packages, files)
      : const <String, Set<String>>{};
  final reasons = [
    for (final change in changes) '`${change.path}`: ${change.rule.reason}',
  ];
  final platforms = _platforms(changes, graph);
  final appCoverage = _editsLibrary(changes, _appPath);
  final arm64 = changed.any(arm64Paths.hasMatch);
  final lockfileIntegrity = changed.any(lockfilePaths.hasMatch);
  if (changes.any((change) => change.rule.selectsEverything)) {
    return _completePlan(
      reasons: reasons,
      packages: packages,
      files: files,
      platforms: platforms,
      appCoverage: appCoverage,
      arm64: arm64,
      lockfileIntegrity: lockfileIntegrity,
    );
  }

  final followed = {
    for (final change in changes)
      if (change.rule.followsImports) change.path,
  };
  final testFiles = _testFiles(files);
  final selected = _selectedTests(
    changes,
    testFiles,
    dependentsOf(followed, graph),
  );
  final tests = _relativeTests(testFiles, selected);
  final analyzesEveryPackage = changes.any(
    (change) => change.rule.analyzesEveryPackage,
  );
  final marked = {
    for (final change in changes)
      if (change.rule.marksPackage) ?change.package,
  };
  final affected = analyzesEveryPackage
      ? [for (final package in packages) package.path]
      : _affectedPackages(marked, packages, files);
  return CiPlan(
    reasons: reasons,
    packages: affected,
    tests: tests,
    generatedCode: _generatesCode(affected, files),
    toolTests: changes.any((change) => change.rule.isCode),
    lintPluginTests: changes.any((change) => change.rule.testsLintPlugin),
    domainTests:
        tests[_domainPath]!.isNotEmpty || _editsLibrary(changes, _domainPath),
    analysisTests:
        tests[_analysisPath]!.isNotEmpty ||
        _editsLibrary(changes, _analysisPath),
    appCoverage: appCoverage,
    platforms: platforms,
    arm64: arm64,
    lockfileIntegrity: lockfileIntegrity,
  );
}

Map<String, String> _parseArguments(List<String> arguments) {
  final values = <String, String>{};
  for (var i = 0; i < arguments.length; i += 2) {
    final flag = arguments[i];
    if (!_flags.contains(flag)) {
      throw FormatException('Unknown argument: $flag');
    }
    if (i + 1 == arguments.length || arguments[i + 1].isEmpty) {
      throw FormatException('$flag needs a value');
    }
    values[flag] = arguments[i + 1];
  }
  return values;
}

Workflow _workflowNamed(String? name) {
  final match = Workflow.values.where((value) => value.name == name);
  if (match.isEmpty) throw const FormatException('Name a known workflow');
  return match.first;
}

int _run(List<String> arguments) {
  final options = _parseArguments(arguments);
  final workflow = _workflowNamed(options[_workflowFlag]);
  const files = DiskFiles();
  final packages = repoPackages(files.read);
  if (packages.isEmpty) {
    stderr.writeln('ci_plan: no packages found; run from the repository root');
    return _noPackagesExitCode;
  }
  final base = options[_baseFlag];
  final changed = base == null
      ? null
      : {...filesChangedSince(base, includeDeleted: true)};
  final plan = planFor(changed: changed, packages: packages, files: files);
  for (final MapEntry(:key, :value) in plan.outputs(workflow).entries) {
    stdout.writeln('$key=$value');
  }
  final summary = options[_summaryFlag];
  if (summary != null) {
    File(
      summary,
    ).writeAsStringSync(plan.summary(workflow), mode: FileMode.append);
  }
  return 0;
}

void main(List<String> arguments) {
  try {
    exitCode = _run(arguments);
  } on FormatException catch (error) {
    stderr
      ..writeln(error.message)
      ..writeln(_usage);
    exitCode = _usageExitCode;
  } on GitFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = gitFailureExitCode;
  }
}

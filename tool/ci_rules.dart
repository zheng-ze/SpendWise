import 'dart_imports.dart';
import 'integration_plan.dart';

enum RuleScope { anywhere, package, sources }

class PathRule {
  const PathRule({
    required this.reason,
    required this.pattern,
    this.scope = RuleScope.anywhere,
    this.selectsEverything = false,
    this.isCode = true,
    this.testsLintPlugin = false,
    this.analyzesEveryPackage = false,
    this.marksPackage = false,
    this.followsImports = false,
    this.testsWholePackage = false,
    this.mappedTests = const [],
    this.flows = const {},
    this.flowsWhenReached = const {},
  });

  final String reason;
  final RegExp pattern;
  final RuleScope scope;
  final bool selectsEverything;
  final bool isCode;
  final bool testsLintPlugin;
  final bool analyzesEveryPackage;
  final bool marksPackage;
  final bool followsImports;
  final bool testsWholePackage;
  final List<String> mappedTests;
  final Set<FlowPlatform> flows;
  final Set<FlowPlatform> flowsWhenReached;

  bool covers(String path, Iterable<String> packagePaths) {
    if (!pattern.hasMatch(path)) return false;
    if (scope == RuleScope.anywhere) return true;
    final owner = owningPackage(path, packagePaths);
    if (owner == null) return false;
    if (scope == RuleScope.package) return true;
    return sourceDirectories.any((name) => path.startsWith('$owner/$name/'));
  }
}

String? owningPackage(String path, Iterable<String> packagePaths) =>
    packagePaths.where((root) => path.startsWith('$root/')).firstOrNull;

const flowEntryPoints = {
  'app/integration_test/app_test.dart',
  'app/test_driver/integration_test.dart',
};
const Set<FlowPlatform> _reachedPlatforms = {
  FlowPlatform.android,
  FlowPlatform.windows,
  FlowPlatform.linux,
};
final Set<FlowPlatform> allPlatforms = FlowPlatform.values.toSet();

const Map<FlowPlatform, List<String>> _platformTests = {
  FlowPlatform.ios: ['app/test/platform/orientation_config_test.dart'],
};

const _pubspec = r'(^|/)pubspec\.(yaml|lock)$';
const _actions = r'^\.github/actions/';
const _integrationWorkflow = r'^\.github/workflows/integration\.yml$';

final RegExp arm64Paths = RegExp(
  '^app/android/|^packages/ocr/|$_pubspec|$_actions|$_integrationWorkflow',
);
final RegExp lockfilePaths = RegExp(
  '$_pubspec|$_actions|^\\.github/workflows/security\\.yml\$',
);

final PathRule unrecognisedRule = PathRule(
  reason: 'unrecognised path, so everything runs',
  pattern: RegExp(''),
  selectsEverything: true,
  testsLintPlugin: true,
  flows: allPlatforms,
);

final List<PathRule> pathRules = [
  PathRule(
    reason: 'the banned-pattern tracker, which tool and plugin tests read',
    pattern: RegExp(r'^docs/BANNED\.md$'),
    testsLintPlugin: true,
  ),
  PathRule(
    reason: 'documentation',
    pattern: RegExp(r'^docs/|\.md$|^\.greptile/'),
    isCode: false,
  ),
  PathRule(
    reason: 'dependencies, CI setup or flow tooling',
    pattern: RegExp(
      '$_pubspec|$_actions|$_integrationWorkflow'
      r'|^tool/(integration|flow_|ci_)|^tool/dart_imports\.dart$',
    ),
    selectsEverything: true,
    testsLintPlugin: true,
    flows: allPlatforms,
  ),
  PathRule(
    reason: 'repository tooling, CI or analysis options',
    pattern: RegExp(
      r'^tool/|^\.github/|^\.githooks/|(^|/)analysis_options\.yaml$',
    ),
    selectsEverything: true,
    testsLintPlugin: true,
  ),
  PathRule(
    reason: 'the lint plugin, which every package loads',
    pattern: RegExp('^packages/spendwise_lints/'),
    testsLintPlugin: true,
    analyzesEveryPackage: true,
  ),
  PathRule(
    reason: 'platform-dependent Dart, followed through imports',
    pattern: RegExp(
      '^app/lib/persistence/database/'
      r'|^app/lib/boot/platform_info\.dart$'
      r'|^app/lib/ui/shell/shell_providers\.dart$',
    ),
    marksPackage: true,
    followsImports: true,
    flows: allPlatforms,
  ),
  for (final platform in FlowPlatform.values)
    PathRule(
      reason: 'the ${platform.name} runner folder',
      pattern: RegExp('^app/${platform.name}/'),
      marksPackage: true,
      mappedTests: _platformTests[platform] ?? const [],
      flows: {platform},
    ),
  PathRule(
    reason: 'database schema snapshots, read from disk by a test',
    pattern: RegExp('^app/drift_schemas/'),
    marksPackage: true,
    mappedTests: const ['app/test/persistence/schema_snapshot_test.dart'],
  ),
  PathRule(
    reason: 'OCR fixtures, read from disk by a test',
    pattern: RegExp('^packages/ocr/test/fixtures/'),
    marksPackage: true,
    mappedTests: const ['packages/ocr/test/fixtures_corpus_test.dart'],
  ),
  PathRule(
    reason: 'test configuration for the whole package',
    pattern: RegExp(r'(^|/)(flutter_test_config\.dart|dart_test\.yaml)$'),
    scope: RuleScope.package,
    marksPackage: true,
    testsWholePackage: true,
  ),
  PathRule(
    reason: 'Dart source, followed through imports',
    pattern: RegExp(r'\.dart$'),
    scope: RuleScope.sources,
    marksPackage: true,
    followsImports: true,
    flowsWhenReached: _reachedPlatforms,
  ),
];

PathRule ruleFor(String path, Iterable<String> packagePaths) =>
    pathRules.firstWhere(
      (rule) => rule.covers(path, packagePaths),
      orElse: () => unrecognisedRule,
    );

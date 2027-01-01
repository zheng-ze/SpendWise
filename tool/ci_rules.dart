import 'dart_imports.dart';
import 'integration_plan.dart';

enum RuleScope { anywhere, package, sources }

class PathRule {
  const PathRule({
    required this.reason,
    required this.pattern,
    this.scope = RuleScope.anywhere,
    this.selectsEverything = false,
    this.entryPoint,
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
  final String? entryPoint;
  final bool isCode;
  final bool testsLintPlugin;
  final bool analyzesEveryPackage;
  final bool marksPackage;
  final bool followsImports;
  final bool testsWholePackage;
  final List<String> mappedTests;
  final Set<FlowPlatform> flows;
  final Set<FlowPlatform> flowsWhenReached;

  bool covers(
    String path,
    Iterable<String> packagePaths,
    Map<String, Set<String>> toolingImports,
  ) {
    if (toolingImports[entryPoint]?.contains(path) ?? false) return true;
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

const plannerEntryPoint = 'tool/ci_plan.dart';
const runnerEntryPoint = 'tool/integration.dart';
const Set<FlowPlatform> _reachedPlatforms = {
  FlowPlatform.android,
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
final RegExp proofPaths = RegExp(
  r'^proofs/(?!.*\.md$)|^packages/[^/]+/test/generated/'
  r'|^tool/check_proofs\.sh$|^\.github/workflows/proofs\.yml$',
);
final RegExp lockfilePaths = RegExp(
  '$_pubspec|$_actions|^\\.github/workflows/security\\.yml\$',
);

final PathRule unrecognisedRule = PathRule(
  reason: 'unrecognised path, so everything runs',
  pattern: RegExp(''),
  selectsEverything: true,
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
    reason: 'Lean proofs, checked by their own job',
    pattern: RegExp('^proofs/'),
    isCode: false,
  ),
  PathRule(
    reason: 'dependencies, CI setup or the flow runner',
    pattern: RegExp(
      '$_pubspec|$_actions|$_integrationWorkflow'
      r'|^tool/(packages\.txt|ci_gate\.sh)$',
    ),
    entryPoint: runnerEntryPoint,
    selectsEverything: true,
    flows: allPlatforms,
  ),
  PathRule(
    reason: 'the CI planner, which the flows on Linux exercise',
    pattern: RegExp('^${RegExp.escape(plannerEntryPoint)}\$'),
    entryPoint: plannerEntryPoint,
    selectsEverything: true,
    flows: const {FlowPlatform.linux},
  ),
  PathRule(
    reason: 'repository automation that needs only tool tests and hygiene',
    pattern: RegExp(
      r'(^|/)\.gitignore$|^\.githooks/'
      r'|^\.github/(ISSUE_TEMPLATE/|(dependabot|zizmor)\.yml$'
      r'|workflows/(security|pull-request-text|proofs)\.yml$)',
    ),
  ),
  PathRule(
    reason: 'CI or analysis options',
    pattern: RegExp(r'^\.github/|(^|/)analysis_options\.yaml$'),
    selectsEverything: true,
  ),
  PathRule(
    reason: 'repository tooling',
    pattern: RegExp('^tool/'),
    analyzesEveryPackage: true,
  ),
  PathRule(
    reason: 'the lint plugin or its canary, which every analysis loads',
    pattern: RegExp('^(packages/spendwise_lints|lint_canary)/'),
    testsLintPlugin: true,
    analyzesEveryPackage: true,
  ),
  PathRule(
    reason: 'platform-dependent Dart, followed through imports',
    pattern: RegExp(
      '^app/lib/persistence/database/'
      r'|^app/lib/boot/platform_info\.dart$'
      r'|^app/lib/ui/common/layout/layout_mode\.dart$',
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
    reason: 'Dart without UI or platform code, followed through imports',
    pattern: RegExp(
      '^(packages/(domain|analysis)|app/lib/(boot|ledger|persistence|settings))'
      r'/.*\.dart$',
    ),
    scope: RuleScope.sources,
    marksPackage: true,
    followsImports: true,
    flowsWhenReached: const {FlowPlatform.linux},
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

PathRule ruleFor(
  String path,
  Iterable<String> packagePaths,
  Map<String, Set<String>> toolingImports,
) => pathRules.firstWhere(
  (rule) => rule.covers(path, packagePaths, toolingImports),
  orElse: () => unrecognisedRule,
);

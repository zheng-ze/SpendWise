const dartExtension = '.dart';
const generatedSuffix = '.g.dart';

class ConventionRule {
  const ConventionRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
    required this.pattern,
    required this.include,
    this.exclude = const [],
    this.skipComments = false,
    this.allowedLines = const [],
  });

  final String id;
  final String group;
  final String banned;
  final String alternative;
  final RegExp pattern;

  /// Path prefixes the rule covers, minus any under [exclude].
  final List<String> include;
  final List<String> exclude;
  final bool skipComments;

  /// Line fragments the rule tolerates. Remove an entry when its line is fixed.
  final List<String> allowedLines;

  /// A path inside the rule's scope, used to run its fixtures.
  String get samplePath => '${include.first}sample.dart';

  bool appliesTo(String path) {
    if (!isSource(path)) return false;
    if (exclude.any(path.startsWith)) return false;
    return include.any(path.startsWith);
  }

  bool isViolation(String line) {
    if (!pattern.hasMatch(line)) return false;
    if (skipComments && line.trimLeft().startsWith('//')) return false;
    return !allowedLines.any(line.contains);
  }
}

class Violation {
  const Violation(this.rule, this.path, this.lineNumber);

  final ConventionRule rule;
  final String path;
  final int lineNumber;

  @override
  String toString() =>
      '$path:$lineNumber: [${rule.id}] ${rule.banned}; ${rule.alternative}';
}

List<Violation> violationsIn(
  ConventionRule rule,
  String path,
  List<String> lines,
) {
  if (!rule.appliesTo(path)) return const [];
  return [
    for (var i = 0; i < lines.length; i++)
      if (rule.isViolation(lines[i])) Violation(rule, path, i + 1),
  ];
}

bool isSource(String path) =>
    path.endsWith(dartExtension) && !path.endsWith(generatedSuffix);

const _libRoots = ['app/lib/', 'packages/domain/lib/', 'packages/ocr/lib/'];
const _allLibRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
  'packages/spendwise_lints/lib/',
];
const _testRoots = ['app/test/', 'packages/domain/test/', 'packages/ocr/test/'];
const _domainRoots = ['packages/domain/lib/'];
const _uiRoots = ['app/lib/ui/'];

final conventionRules = <ConventionRule>[
  ConventionRule(
    id: 'domain-double',
    group: 'domain',
    banned: 'double in domain code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bdouble\b'),
    include: _domainRoots,
    skipComments: true,
  ),
  ConventionRule(
    id: 'domain-to-utc',
    group: 'domain',
    banned: '.toUtc() in domain code',
    alternative: 'use startOfDayUtc for dates',
    pattern: RegExp(r'\.toUtc\(\)'),
    include: _domainRoots,
    skipComments: true,
  ),
  ConventionRule(
    id: 'domain-wall-clock',
    group: 'domain',
    banned: 'DateTime.now() in domain code',
    alternative: 'inject a clock',
    pattern: RegExp(r'\bDateTime\.now\(\)'),
    include: _domainRoots,
    skipComments: true,
    allowedLines: const ['startOfDayUtc(date ?? DateTime.now())'],
  ),
  ConventionRule(
    id: 'domain-flutter-import',
    group: 'domain',
    banned: 'Flutter or dart:ui import in domain code',
    alternative: 'keep domain pure Dart',
    pattern: RegExp(r"import\s+'(package:flutter|dart:ui)"),
    include: _domainRoots,
    skipComments: true,
  ),
  ConventionRule(
    id: 'widget-build-method',
    group: 'source',
    banned: 'Widget _buildX() method',
    alternative: 'use a local or its own StatelessWidget',
    pattern: RegExp(r'^\s+Widget\s+_build\w*\('),
    include: _libRoots,
  ),
  ConventionRule(
    id: 'lint-suppression',
    group: 'source',
    banned: 'ignore or ignore_for_file comment',
    alternative: 'fix the lint or surface the exception to the owner',
    pattern: RegExp(r'//\s*ignore(_for_file)?:'),
    include: _libRoots,
  ),
  ConventionRule(
    id: 'plain-http',
    group: 'source',
    banned: 'plain http:// URL',
    alternative: 'use https://',
    pattern: RegExp(r"""['"]http://"""),
    include: _libRoots,
  ),
  ConventionRule(
    id: 'app-wall-clock',
    group: 'source',
    banned: 'DateTime.now() outside boot wiring',
    alternative: 'inject a clock',
    pattern: RegExp(r'DateTime\.now\(\)'),
    include: const ['app/lib/'],
    exclude: const ['app/lib/boot/'],
  ),
  ConventionRule(
    id: 'golden-test',
    group: 'source',
    banned: 'golden test during the UI revamp',
    alternative: 'test behavior, not visuals',
    pattern: RegExp(r'matchesGoldenFile|goldenFileComparator'),
    include: _testRoots,
  ),
  ConventionRule(
    id: 'then-chain',
    group: 'source',
    banned: '.then() chain',
    alternative: 'use async/await',
    pattern: RegExp(r'\.then\('),
    include: _allLibRoots,
  ),
  ConventionRule(
    id: 'ui-boundary-import',
    group: 'ui',
    banned: 'app/lib/ui import from ledger/ or settings/',
    alternative:
        'read through a view model; only settings/display_preferences.dart is allowed',
    pattern: RegExp(r"^import 'package:spendwise/(ledger|settings)/"),
    include: _uiRoots,
    allowedLines: const [
      "package:spendwise/settings/display_preferences.dart'",
    ],
  ),
];

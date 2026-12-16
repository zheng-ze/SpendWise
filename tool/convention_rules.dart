const dartExtension = '.dart';
const generatedSuffix = '.g.dart';

typedef PathFilter = bool Function(String path);

class ConventionRule {
  const ConventionRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
    required this.pattern,
    required this.appliesTo,
    required this.samplePath,
    this.skipComments = false,
    this.allowedLines = const [],
  });

  final String id;
  final String group;
  final String banned;
  final String alternative;
  final RegExp pattern;
  final PathFilter appliesTo;

  /// A path inside the rule's scope, used to run its fixtures.
  final String samplePath;
  final bool skipComments;

  /// Line fragments the rule tolerates. Remove an entry when its line is fixed.
  final List<String> allowedLines;

  bool isViolation(String line) {
    if (skipComments && line.trimLeft().startsWith('//')) return false;
    if (allowedLines.any(line.contains)) return false;
    return pattern.hasMatch(line);
  }
}

class Violation {
  const Violation(this.rule, this.path, this.lineNumber, this.line);

  final ConventionRule rule;
  final String path;
  final int lineNumber;
  final String line;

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
  final found = <Violation>[];
  for (var i = 0; i < lines.length; i++) {
    if (!rule.isViolation(lines[i])) continue;
    found.add(Violation(rule, path, i + 1, lines[i].trim()));
  }
  return found;
}

bool _isSource(String path) =>
    path.endsWith(dartExtension) && !path.endsWith(generatedSuffix);

bool _under(String path, List<String> roots) =>
    _isSource(path) && roots.any(path.startsWith);

const _libRoots = ['app/lib/', 'packages/domain/lib/', 'packages/ocr/lib/'];
const _testRoots = ['app/test/', 'packages/domain/test/', 'packages/ocr/test/'];
const _domainRoot = ['packages/domain/lib/'];
const _bootRoot = 'app/lib/boot/';
const _uiRoot = ['app/lib/ui/'];
const _allLibDirectories = '/lib/';

bool _isDomain(String path) => _under(path, _domainRoot);
bool _isSourceRoot(String path) => _under(path, _libRoots);
bool _isTestRoot(String path) => _under(path, _testRoots);
bool _isUi(String path) => _under(path, _uiRoot);
bool _isAppLibOutsideBoot(String path) =>
    _under(path, const ['app/lib/']) && !path.startsWith(_bootRoot);
bool _isAnyLib(String path) =>
    _isSource(path) && '/$path'.contains(_allLibDirectories);

final conventionRules = <ConventionRule>[
  ConventionRule(
    id: 'domain-double',
    group: 'domain',
    banned: 'double in domain code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bdouble\b'),
    appliesTo: _isDomain,
    samplePath: 'packages/domain/lib/sample.dart',
    skipComments: true,
  ),
  ConventionRule(
    id: 'domain-to-utc',
    group: 'domain',
    banned: '.toUtc() in domain code',
    alternative: 'use startOfDayUtc for dates',
    pattern: RegExp(r'\.toUtc\(\)'),
    appliesTo: _isDomain,
    samplePath: 'packages/domain/lib/sample.dart',
    skipComments: true,
  ),
  ConventionRule(
    id: 'domain-wall-clock',
    group: 'domain',
    banned: 'DateTime.now() in domain code',
    alternative: 'inject a clock',
    pattern: RegExp(r'\bDateTime\.now\(\)'),
    appliesTo: _isDomain,
    samplePath: 'packages/domain/lib/sample.dart',
    skipComments: true,
    allowedLines: const ['startOfDayUtc(date ?? DateTime.now())'],
  ),
  ConventionRule(
    id: 'domain-flutter-import',
    group: 'domain',
    banned: 'Flutter or dart:ui import in domain code',
    alternative: 'keep domain pure Dart',
    pattern: RegExp(r"import\s+'(package:flutter|dart:ui)"),
    appliesTo: _isDomain,
    samplePath: 'packages/domain/lib/sample.dart',
    skipComments: true,
  ),
  ConventionRule(
    id: 'widget-build-method',
    group: 'source',
    banned: 'Widget _buildX() method',
    alternative: 'use a local or its own StatelessWidget',
    pattern: RegExp(r'^\s+Widget\s+_build\w*\('),
    appliesTo: _isSourceRoot,
    samplePath: 'app/lib/ui/sample.dart',
  ),
  ConventionRule(
    id: 'lint-suppression',
    group: 'source',
    banned: 'ignore or ignore_for_file comment',
    alternative: 'fix the lint or surface the exception to the owner',
    pattern: RegExp(r'//\s*ignore(_for_file)?:'),
    appliesTo: _isSourceRoot,
    samplePath: 'app/lib/sample.dart',
  ),
  ConventionRule(
    id: 'plain-http',
    group: 'source',
    banned: 'plain http:// URL',
    alternative: 'use https://',
    pattern: RegExp(r"""['"]http://"""),
    appliesTo: _isSourceRoot,
    samplePath: 'app/lib/sample.dart',
  ),
  ConventionRule(
    id: 'app-wall-clock',
    group: 'source',
    banned: 'DateTime.now() outside boot wiring',
    alternative: 'inject a clock',
    pattern: RegExp(r'DateTime\.now\(\)'),
    appliesTo: _isAppLibOutsideBoot,
    samplePath: 'app/lib/ui/sample.dart',
  ),
  ConventionRule(
    id: 'golden-test',
    group: 'source',
    banned: 'golden test during the UI revamp',
    alternative: 'test behavior, not visuals',
    pattern: RegExp(r'matchesGoldenFile|goldenFileComparator'),
    appliesTo: _isTestRoot,
    samplePath: 'app/test/sample_test.dart',
  ),
  ConventionRule(
    id: 'then-chain',
    group: 'source',
    banned: '.then() chain',
    alternative: 'use async/await',
    pattern: RegExp(r'\.then\('),
    appliesTo: _isAnyLib,
    samplePath: 'packages/analysis/lib/sample.dart',
  ),
  ConventionRule(
    id: 'ui-boundary-import',
    group: 'ui',
    banned: 'app/lib/ui import from ledger/ or settings/',
    alternative:
        'read through a view model; only settings/display_preferences.dart is allowed',
    pattern: RegExp(r"^import 'package:spendwise/(ledger|settings)/"),
    appliesTo: _isUi,
    samplePath: 'app/lib/ui/sample.dart',
    allowedLines: const [
      "package:spendwise/settings/display_preferences.dart'",
    ],
  ),
];

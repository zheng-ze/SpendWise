const dartExtension = '.dart';
const generatedSuffix = '.g.dart';

class ConventionRule {
  const ConventionRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
    required this.include,
    this.pattern,
    this.lineFinder,
    this.exclude = const [],
    this.allowedLines = const [],
    this.seamPatterns = const {},
  }) : assert(
         (pattern == null) != (lineFinder == null),
         'a rule sets exactly one of pattern and lineFinder',
       );

  final String id;
  final String group;
  final String banned;
  final String alternative;
  final RegExp? pattern;
  final List<int> Function(List<String> lines)? lineFinder;

  final List<String> include;
  final List<String> exclude;

  final List<String> allowedLines;

  final Map<String, RegExp> seamPatterns;

  String get samplePath => '${include.first}sample.dart';

  bool appliesTo(String path) {
    if (!isSource(path)) return false;
    if (exclude.any(path.startsWith)) return false;
    return include.any(path.startsWith);
  }

  RegExp? patternFor(String? path) {
    if (path == null) return pattern;
    for (final seam in seamPatterns.entries) {
      if (path.startsWith(seam.key)) return seam.value;
    }
    return pattern;
  }

  bool isViolation(String line, {String? path}) {
    final pattern = patternFor(path);
    if (pattern == null || !pattern.hasMatch(line)) return false;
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
  final finder = rule.lineFinder;
  if (finder != null) {
    return [for (final number in finder(lines)) Violation(rule, path, number)];
  }
  return [
    for (var i = 0; i < lines.length; i++)
      if (rule.isViolation(lines[i], path: path)) Violation(rule, path, i + 1),
  ];
}

bool isSource(String path) =>
    path.endsWith(dartExtension) && !path.endsWith(generatedSuffix);

const _integrationTestRoot = 'app/integration_test/';
const unitTestRoots = [
  'app/test/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
  'packages/test_support/test/',
];
const List<String> allTestRoots = [
  ...unitTestRoots,
  'packages/spendwise_lints/test/',
  _integrationTestRoot,
];
const List<String> testRoots = [...allTestRoots, 'tool/test/'];

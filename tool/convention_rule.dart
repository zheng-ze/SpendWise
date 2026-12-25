import 'findings.dart';

const dartExtension = '.dart';
const generatedSuffix = '.g.dart';
const typeArguments = '(?:<[^;]*?>)?';

class ConventionRule extends RepoRule {
  const ConventionRule({
    required super.id,
    required super.group,
    required super.banned,
    required super.alternative,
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

List<Finding> violationsIn(
  ConventionRule rule,
  String path,
  List<String> lines,
) {
  if (!rule.appliesTo(path)) return const [];
  final finder = rule.lineFinder;
  if (finder != null) {
    return [for (final number in finder(lines)) rule.at(path, number)];
  }
  return [
    for (var i = 0; i < lines.length; i++)
      if (rule.isViolation(lines[i], path: path)) rule.at(path, i + 1),
  ];
}

bool isSource(String path) =>
    path.endsWith(dartExtension) && !path.endsWith(generatedSuffix);

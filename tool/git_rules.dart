import 'git_changed.dart';

class GitRule {
  const GitRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
    required this.paths,
  });

  final String id;
  final String group;
  final String banned;
  final String alternative;
  final List<String> paths;
}

class GitViolation {
  const GitViolation(this.rule, this.path);

  final GitRule rule;
  final String path;

  @override
  String toString() =>
      '$path: [${rule.id}] ${rule.banned}; ${rule.alternative}';
}

const releasedSnapshots = 'app/drift_schemas/';

const gitRules = <GitRule>[
  GitRule(
    id: 'DATA-6',
    group: 'persistence',
    banned: 'editing or deleting a released drift schema snapshot',
    alternative: 'add a new migration step',
    paths: [releasedSnapshots],
  ),
];

List<GitViolation> gitViolations({
  required String? mode,
  required String? value,
  required String? group,
}) {
  final rules = gitRules.where((rule) => group == null || rule.group == group);
  return [for (final rule in rules) ..._violationsOf(rule, mode, value)];
}

List<GitViolation> _violationsOf(GitRule rule, String? mode, String? value) {
  final altered = switch (mode) {
    '--base' when value != null => alteredPaths(['$value...HEAD'], rule.paths),
    '--staged' => alteredPaths(['--cached'], rule.paths),
    '--all' => alteredSinceDefaultBranch(rule.paths),
    _ => const <String>[],
  };
  return [for (final path in altered) GitViolation(rule, path)];
}

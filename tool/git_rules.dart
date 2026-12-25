import 'findings.dart';
import 'git_changed.dart';

class GitRule extends RepoRule {
  const GitRule({
    required super.id,
    required super.group,
    required super.banned,
    required super.alternative,
    required this.paths,
  });

  final List<String> paths;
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

List<Finding> gitViolations({
  required String? mode,
  required String? value,
  required String? group,
}) {
  final rules = gitRules.where((rule) => group == null || rule.group == group);
  return [for (final rule in rules) ..._violationsOf(rule, mode, value)];
}

List<Finding> _violationsOf(GitRule rule, String? mode, String? value) {
  final altered = switch (mode) {
    '--base' when value != null => alteredPaths(['$value...HEAD'], rule.paths),
    '--staged' => alteredInIndex(rule.paths),
    '--all' => alteredSinceDefaultBranch(rule.paths),
    _ => const <String>[],
  };
  return [for (final path in altered) rule.at(path, 1)];
}

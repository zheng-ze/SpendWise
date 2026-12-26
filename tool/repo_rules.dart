import 'findings.dart';
import 'git_rules.dart';
import 'hygiene_rules.dart';
import 'import_graph.dart';
import 'knowledge_rules.dart';
import 'lint_config_rules.dart';
import 'pubspec_rules.dart';

const List<RepoRule> repoRules = [
  ...gitRules,
  ...pubspecRules,
  ...graphRules,
  ...lintConfigRules,
  ...hygieneRules,
  ...knowledgeRules,
];

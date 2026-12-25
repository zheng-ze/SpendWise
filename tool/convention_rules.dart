import 'boundary_rules.dart';
import 'code_rules.dart';
import 'convention_rule.dart';
import 'date_rules.dart';
import 'money_rules.dart';
import 'seam_rules.dart';
import 'security_rules.dart';
import 'test_rules.dart';
import 'ui_rules.dart';

export 'convention_rule.dart';
export 'source_roots.dart';

final conventionRules = <ConventionRule>[
  ...moneyConventionRules,
  ...dateConventionRules,
  ...boundaryConventionRules,
  ...uiConventionRules,
  ...securityConventionRules,
  ...codeConventionRules,
  ...seamConventionRules,
  ...testConventionRules,
];

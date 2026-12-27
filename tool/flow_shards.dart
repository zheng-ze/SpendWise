import 'integration_plan.dart';

class FlowGroup {
  const FlowGroup({required this.file, required this.function});

  final String file;
  final String function;
}

const flowGroups = <String, FlowGroup>{
  'entries': FlowGroup(file: 'entry_flows.dart', function: 'entryFlows'),
  'plans': FlowGroup(file: 'plan_flows.dart', function: 'planFlows'),
  'imports': FlowGroup(file: 'import_flows.dart', function: 'importFlows'),
  'accounts': FlowGroup(file: 'account_flows.dart', function: 'accountFlows'),
  'boot': FlowGroup(file: 'boot_flows.dart', function: 'bootFlows'),
  'budgets': FlowGroup(file: 'budget_flows.dart', function: 'budgetFlows'),
  'categories': FlowGroup(
    file: 'category_flows.dart',
    function: 'categoryFlows',
  ),
  'history': FlowGroup(file: 'history_flows.dart', function: 'historyFlows'),
  'preferences': FlowGroup(
    file: 'preference_flows.dart',
    function: 'preferenceFlows',
  ),
};

const _flowsFromTarget = '../../integration_test/flows';
const _supportFromTarget = '../../integration_test/support';

const _threeShards = [
  ['entries', 'imports', 'preferences'],
  ['plans', 'categories'],
  ['accounts', 'budgets', 'history', 'boot'],
];
const _twoShards = [
  ['entries', 'plans'],
  [
    'imports',
    'accounts',
    'boot',
    'budgets',
    'categories',
    'history',
    'preferences',
  ],
];

List<List<String>> flowShards(FlowPlatform platform) => switch (platform) {
  FlowPlatform.android => _threeShards,
  FlowPlatform.windows || FlowPlatform.linux => _twoShards,
  FlowPlatform.ios || FlowPlatform.macos => [flowGroups.keys.toList()],
};

String flowTargetSource(Map<String, FlowGroup> groups) {
  final files = [for (final group in groups.values) group.file]..sort();
  final lines = [
    "import 'package:integration_test/integration_test.dart';",
    '',
    for (final file in files) "import '$_flowsFromTarget/$file';",
    "import '$_supportFromTarget/flow_test.dart';",
    '',
    'void main() {',
    '  IntegrationTestWidgetsFlutterBinding.ensureInitialized();',
    for (final MapEntry(:key, :value) in groups.entries)
      "  flowGroup('$key', ${value.function});",
    '}',
    '',
  ];
  return lines.join('\n');
}

import 'integration_plan.dart';

class FlowGroup {
  const FlowGroup({required this.file, required this.function});

  final String file;
  final String function;
}

const coreGroup = 'core';

const flowGroups = <String, FlowGroup>{
  coreGroup: FlowGroup(file: 'core_flows.dart', function: 'coreFlows'),
  'entries': FlowGroup(file: 'entry_flows.dart', function: 'entryFlows'),
  'plans': FlowGroup(file: 'plan_flows.dart', function: 'planFlows'),
  'imports': FlowGroup(file: 'import_flows.dart', function: 'importFlows'),
  'accounts': FlowGroup(file: 'account_flows.dart', function: 'accountFlows'),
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

const List<List<String>> _threeShards = [
  [coreGroup, 'imports', 'budgets', 'preferences'],
  ['entries', 'plans'],
  ['accounts', 'categories', 'history'],
];
const List<List<String>> _twoShards = [
  [coreGroup, 'imports', 'budgets', 'preferences', 'history'],
  ['entries', 'plans', 'accounts', 'categories'],
];

List<List<String>> flowShards(FlowPlatform platform) => switch (platform) {
  FlowPlatform.android => _threeShards,
  FlowPlatform.windows => _twoShards,
  FlowPlatform.ios ||
  FlowPlatform.macos ||
  FlowPlatform.linux => [flowGroups.keys.toList()],
};

typedef FlowMachine = ({String name, String runner, String wrapper});

FlowMachine flowMachine(FlowPlatform platform) => switch (platform) {
  FlowPlatform.ios => (name: 'iOS', runner: 'macos-26', wrapper: ''),
  FlowPlatform.android => (
    name: 'Android',
    runner: 'ubuntu-24.04',
    wrapper: '',
  ),
  FlowPlatform.macos => (name: 'macOS', runner: 'macos-26', wrapper: ''),
  FlowPlatform.linux => (
    name: 'Linux',
    runner: 'ubuntu-24.04',
    wrapper: 'xvfb-run --auto-servernum',
  ),
  FlowPlatform.windows => (
    name: 'Windows',
    runner: 'windows-2022',
    wrapper: '',
  ),
};

String flowTargetSource(Iterable<FlowGroup> groups) {
  final files = [for (final group in groups) group.file]..sort();
  final lines = [
    "import 'package:integration_test/integration_test.dart';",
    '',
    for (final file in files) "import '$_flowsFromTarget/$file';",
    '',
    'void main() {',
    '  IntegrationTestWidgetsFlutterBinding.ensureInitialized();',
    for (final group in groups) '  ${group.function}();',
    '}',
    '',
  ];
  return lines.join('\n');
}

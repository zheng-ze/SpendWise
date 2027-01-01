import '../../flow_shards.dart';

const _support = 'app/integration_test/support';
const _robots = '$_support/robots';
const _ui = 'app/lib/ui';

String _imports(List<String> uris) =>
    [for (final uri in uris) "import '$uri';", ''].join('\n');

String _lib(String path) => 'package:spendwise/$path';

String _flow(List<String> robots) => _imports([
  '../support/flow_test.dart',
  for (final robot in robots) '../support/robots/${robot}_robot.dart',
]);

String _robot(String libPath) =>
    _imports(['../screen_driver.dart', _lib(libPath)]);

Map<String, String> flowEntryFiles() => {
  '$_support/flow_app.dart': _imports([_lib('main.dart')]),
  'app/test_driver/integration_test.dart': '',
  for (final FlowGroup(:file) in flowGroups.values)
    'app/integration_test/flows/$file': _imports(['../support/flow_app.dart']),
};

Map<String, String> flowRepository() => {
  'app/integration_test/app_test.dart': _imports([
    for (final FlowGroup(:file) in flowGroups.values) 'flows/$file',
  ]),
  'app/test_driver/integration_test.dart': _imports([
    '../integration_test/support/report_keys.dart',
  ]),
  '$_support/report_keys.dart': '',
  '$_support/flow_app.dart': _imports([
    _lib('main.dart'),
    _lib('boot/app_bindings.dart'),
    'settle.dart',
  ]),
  '$_support/flow_test.dart': _imports(['flow_app.dart']),
  '$_support/settle.dart': '',
  '$_support/screen_driver.dart': '',
  '$_robots/navigation_robot.dart': _robot('ui/shell/phone_bar.dart'),
  '$_robots/budgets_robot.dart': _robot('ui/budgets/budgets_screen.dart'),
  '$_robots/accounts_robot.dart': _robot('ui/accounts/accounts_screen.dart'),
  '$_robots/settings_robot.dart': _robot('ui/settings/settings_screen.dart'),
  '$_robots/import_robot.dart': _robot('import/xlsx/reader.dart'),
  'app/integration_test/flows/core_flows.dart': _flow(['import', 'accounts']),
  'app/integration_test/flows/entry_flows.dart': _flow(['budgets']),
  'app/integration_test/flows/plan_flows.dart': _flow(['navigation']),
  'app/integration_test/flows/import_flows.dart': _flow(['import']),
  'app/integration_test/flows/account_flows.dart': _flow(['accounts']),
  'app/integration_test/flows/budget_flows.dart': _flow(['budgets']),
  'app/integration_test/flows/category_flows.dart': _flow(['navigation']),
  'app/integration_test/flows/history_flows.dart': _flow(['navigation']),
  'app/integration_test/flows/preference_flows.dart': _flow(['settings']),
  'app/lib/main.dart': _imports([
    'ledger/ledger.dart',
    'ui/shell/shell.dart',
    'boot/save_state.dart',
  ]),
  'app/lib/ledger/ledger.dart': '',
  'app/lib/boot/app_bindings.dart': _imports([_lib('import/xlsx/reader.dart')]),
  'app/lib/boot/save_state.dart': '',
  'app/lib/import/xlsx/reader.dart': '',
  '$_ui/shell/shell.dart': _imports([
    'phone_bar.dart',
    '../money/money_flow.dart',
    '../settings/settings_screen.dart',
    '../format/money_format.dart',
  ]),
  '$_ui/shell/phone_bar.dart': '',
  '$_ui/money/money_flow.dart': _imports([
    '../budgets/budgets_screen.dart',
    '../budgets/budgets_header.dart',
    '../accounts/accounts_screen.dart',
    '../stats/stats_screen.dart',
  ]),
  '$_ui/format/money_format.dart': '',
  '$_ui/budgets/budgets_screen.dart': _imports([
    '../format/money_format.dart',
    '../common/row.dart',
    'package:analysis/budget_spend.dart',
  ]),
  '$_ui/budgets/budgets_header.dart': _imports(['../common/header.dart']),
  '$_ui/common/header.dart': '',
  '$_ui/accounts/accounts_screen.dart': _imports(['../common/row.dart']),
  '$_ui/common/row.dart': '',
  '$_ui/settings/settings_screen.dart': '',
  '$_ui/stats/stats_screen.dart': _imports(['../common/chart.dart']),
  '$_ui/common/chart.dart': '',
  'packages/analysis/lib/budget_spend.dart': '',
  'app/lib/unreached.dart': '',
  'app/test/screen_test.dart': _imports([
    _lib('ui/budgets/budgets_screen.dart'),
  ]),
  'app/test/support/pump.dart': '',
};

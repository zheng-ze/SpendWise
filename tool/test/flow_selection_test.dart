import 'package:test/test.dart';

import '../dart_imports.dart';
import '../flow_selection.dart';
import '../flow_shards.dart';
import '../repo_packages.dart';

import 'support/flow_repository.dart';
import 'support/memory_files.dart';

const _packages = [
  RepoPackage(path: 'packages/analysis', name: 'analysis'),
  RepoPackage(path: 'app', name: 'spendwise'),
];
const _support = 'app/integration_test/support';
const _flows = 'app/integration_test/flows';
const _ui = 'app/lib/ui';
const _budgetGroups = ['entries', 'budgets'];
const _accountGroups = ['core', 'accounts'];
const _navigationGroups = ['plans', 'categories', 'history'];
final List<String> _everyGroup = flowGroups.keys.toList();

FlowSelection _selection(Map<String, String> repository) {
  final files = MemoryFiles(repository);
  return FlowSelection(files, () => dependencyGraph(_packages, files));
}

Map<String, String> _reasons(String path, {Map<String, String>? repository}) =>
    _selection(repository ?? flowRepository()).groupsFor(path);

List<String> _groups(String path, {Map<String, String>? repository}) =>
    _reasons(path, repository: repository).keys.toList();

void main() {
  group('shared code selects only the core group', () {
    for (final path in [
      'app/lib/main.dart',
      'app/lib/ledger/ledger.dart',
      'app/lib/boot/app_bindings.dart',
      'app/lib/boot/save_state.dart',
      '$_ui/shell/shell.dart',
      '$_ui/money/money_flow.dart',
      '$_ui/format/money_format.dart',
      'app/test_driver/integration_test.dart',
      '$_support/report_keys.dart',
    ]) {
      test(path, () {
        expect(_groups(path), [coreGroup]);
        expect(_reasons(path).values.first, '`$path` is shared code');
      });
    }
  });

  group('support code every flow reaches selects every group', () {
    for (final path in [
      '$_support/flow_app.dart',
      '$_support/flow_test.dart',
      '$_support/screen_driver.dart',
    ]) {
      test(path, () {
        expect(_groups(path), _everyGroup);
      });
    }
  });

  group('a feature selects the groups that reach it', () {
    for (final (path, groups) in [
      ('$_ui/budgets/budgets_screen.dart', _budgetGroups),
      ('$_ui/accounts/accounts_screen.dart', _accountGroups),
      ('$_ui/settings/settings_screen.dart', ['preferences']),
      ('app/lib/import/xlsx/reader.dart', ['core', 'imports']),
    ]) {
      test(path, () {
        expect(_groups(path), groups);
        expect(
          _reasons(path).values.first,
          '`$path` is in a feature this group covers',
        );
      });
    }

    test('for a file that only money imports', () {
      expect(_groups('$_ui/budgets/budgets_header.dart'), _budgetGroups);
    });

    test('for a deleted file', () {
      expect(_groups('$_ui/budgets/deleted.dart'), _budgetGroups);
    });
  });

  test('a file only a feature uses selects the groups of that feature', () {
    const path = 'packages/analysis/lib/budget_spend.dart';

    expect(_groups(path), _budgetGroups);
    expect(
      _reasons(path).values.first,
      "`$path` is reached by this group's flows",
    );
  });

  test('reaching a feature reaches what its other files import', () {
    expect(_groups('$_ui/common/header.dart'), _budgetGroups);
  });

  test('code outside features that the core flows reach selects only them', () {
    const path = '$_ui/common/row.dart';

    expect(_groups(path), [coreGroup]);
    expect(
      _reasons(path).values.first,
      '`$path` is outside every feature and the core flows reach it',
    );
  });

  group('a feature that no group reaches selects the core group', () {
    for (final path in [
      '$_ui/stats/stats_screen.dart',
      '$_ui/stats/deleted.dart',
      '$_ui/common/chart.dart',
    ]) {
      test(path, () {
        expect(_groups(path), [coreGroup]);
        expect(
          _reasons(path).values.first,
          '`$path` is used by the app and no flow group covers it',
        );
      });
    }
  });

  group('flows and robots select the groups that reach them', () {
    for (final (path, groups) in [
      ('$_flows/budget_flows.dart', ['budgets']),
      ('$_support/robots/budgets_robot.dart', _budgetGroups),
      ('$_support/robots/navigation_robot.dart', _navigationGroups),
    ]) {
      test(path, () {
        expect(_groups(path), groups);
      });
    }
  });

  test('a robot that starts importing a feature changes the selection', () {
    final repository = flowRepository()
      ..['$_support/robots/settings_robot.dart'] =
          "import 'package:spendwise/ui/budgets/budgets_header.dart';";

    final groups = _groups(
      '$_ui/budgets/budgets_screen.dart',
      repository: repository,
    );

    expect(groups, ['entries', 'budgets', 'preferences']);
  });

  group('code no flow or app reaches selects no group', () {
    for (final path in [
      'app/integration_test/app_test.dart',
      'app/test/screen_test.dart',
      'app/test/support/pump.dart',
      'app/lib/unreached.dart',
      '$_ui/unused/unused_screen.dart',
    ]) {
      test(path, () {
        expect(_groups(path), isEmpty);
      });
    }
  });

  group('fails with the name of a missing entry file', () {
    for (final path in [
      '$_support/flow_app.dart',
      'app/test_driver/integration_test.dart',
      '$_flows/budget_flows.dart',
    ]) {
      test(path, () {
        final repository = flowRepository()..remove(path);

        expect(
          () => _groups('app/lib/main.dart', repository: repository),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains(path),
            ),
          ),
        );
      });
    }
  });
}

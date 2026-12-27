import 'package:test/test.dart';

import '../flow_rules.dart';
import '../import_graph.dart';
import '../repo_packages.dart';

import 'support/memory_files.dart';

const _app = RepoPackage(path: 'app', name: 'spendwise');
const _robots = 'app/integration_test/support/robots';
const _flowApp = 'app/integration_test/support/flow_app.dart';
const _budgets = 'app/lib/ui/budgets/budgets_screen.dart';
const _plans = 'app/lib/ui/plans/plans_screen.dart';
const _reader = 'app/lib/import/xlsx/reader.dart';
const _shell = 'app/lib/ui/shell/shell.dart';
const _main = 'app/lib/main.dart';
const _budgetsRobot = '$_robots/budgets_robot.dart';
const _plansRobot = '$_robots/plans_robot.dart';
const _importRobot = '$_robots/import_robot.dart';
const _navigationRobot = '$_robots/navigation_robot.dart';
const _bootRobot = '$_robots/boot_robot.dart';
const _unrelated = 'app/lib/boot/save_state.dart';

String _imports(List<String> paths) => [
  for (final path in paths)
    "import 'package:spendwise/${path.substring('app/lib/'.length)}';",
  '',
].join('\n');

const _importsFlowApp = "import '../flow_app.dart';\n";
const _importsNavigation = "import 'navigation_robot.dart';\n";
const _importsPlansRobot = "import 'plans_robot.dart';\n";

Map<String, String> _clean() => {
  _main: _imports([_shell]),
  _shell: _imports([_budgets, _plans]),
  _budgets: '',
  _plans: '',
  _reader: '',
  _unrelated: '',
  _flowApp: _imports([_main]),
  _budgetsRobot: '$_importsFlowApp$_importsNavigation${_imports([_budgets])}',
  _plansRobot: _imports([_plans]),
  _importRobot: _imports([_reader]),
  _navigationRobot: _importsFlowApp,
  _bootRobot: _importsFlowApp,
};

List<String> _found(Map<String, String> files, {Set<String>? selected}) {
  final graph = importGraph(const [_app], MemoryFiles(files));
  return [
    for (final finding in flowRobotFindings(graph, selected: selected))
      '$finding',
  ];
}

String _uncovered(String robot, String detail) =>
    '${flowRobotRule.at(robot, 1, detail: detail)}';

String _reached(List<String> chain, {int line = 1}) =>
    '${flowRobotRule.at(chain.first, line, detail: chain.join(' -> '))}';

void _expectFound(
  Map<String, String> files,
  String expected, {
  required String relevant,
}) {
  expect(_found(files), [expected]);
  expect(_found(files, selected: {relevant}), [expected]);
  expect(_found(files, selected: {_unrelated}), isEmpty);
}

void main() {
  group('BOUND-27', () {
    test('accepts a repository where each robot drives its feature', () {
      expect(_found(_clean()), isEmpty);
      expect(_found(_clean(), selected: {_budgets}), isEmpty);
      expect(_found(_clean(), selected: {_unrelated}), isEmpty);
    });

    group('a missing robot', () {
      final files = _clean()..remove(_plansRobot);
      final expected = _uncovered(
        _plansRobot,
        'app/lib/ui/plans/ has no robot',
      );

      test('is reported when its feature is edited', () {
        _expectFound(files, expected, relevant: _plans);
      });

      test('is reported when any robot is edited or deleted', () {
        _expectFound(files, expected, relevant: _budgetsRobot);
        _expectFound(files, expected, relevant: _plansRobot);
      });

      test('is not reported when another feature is edited', () {
        expect(_found(files, selected: {_budgets}), isEmpty);
      });

      test('is named after the import folder for the importer', () {
        expect(_found(_clean()..remove(_importRobot)), [
          _uncovered(_importRobot, 'app/lib/import/ has no robot'),
        ]);
      });
    });

    test('reports a robot without a direct import of its feature', () {
      final files = _clean()..[_plansRobot] = _importsFlowApp;

      _expectFound(
        files,
        _uncovered(_plansRobot, 'no direct import of app/lib/ui/plans/'),
        relevant: _plans,
      );
    });

    test('reports a robot that imports another feature', () {
      final files = _clean()..[_plansRobot] = _imports([_plans, _budgets]);

      _expectFound(
        files,
        _reached([_plansRobot, _budgets], line: 2),
        relevant: _budgets,
      );
    });

    test('reports a robot that reaches a feature through a shell file', () {
      final files = _clean()..[_importRobot] = _imports([_reader, _shell]);

      expect(_found(files), [
        _reached([_importRobot, _shell, _budgets], line: 2),
        _reached([_importRobot, _shell, _plans], line: 2),
      ]);
      expect(_found(files, selected: {_shell}), hasLength(2));
      expect(_found(files, selected: {_unrelated}), isEmpty);
    });

    test('reports a robot that reaches a feature through another robot', () {
      final files = _clean()
        ..[_budgetsRobot] = '$_importsPlansRobot${_imports([_budgets])}';

      expect(_found(files), [
        _reached([_budgetsRobot, _plansRobot, _plans]),
      ]);
    });

    for (final robot in [_navigationRobot, _bootRobot]) {
      test('reports $robot reaching a feature', () {
        final files = _clean()..[robot] = _imports([_budgets]);

        _expectFound(files, _reached([robot, _budgets]), relevant: robot);
      });
    }
  });
}

import 'findings.dart';
import 'import_chains.dart';
import 'ui_units.dart';

const flowRobotRule = RepoRule(
  id: 'BOUND-27',
  group: boundariesGroup,
  banned:
      'a feature without its robot, or a robot that reaches another feature',
  alternative:
      'give each feature a <feature>_robot.dart that imports it and no other',
);

const _supportRoot = 'app/integration_test/support/';
const _robotsRoot = '${_supportRoot}robots/';
const _flowAppPath = '${_supportRoot}flow_app.dart';
const _robotSuffix = '_robot.dart';
const _fileStartLine = 1;

String _robotOf(String feature) {
  final name = feature.split('/').reversed.elementAt(1);
  return '$_robotsRoot$name$_robotSuffix';
}

bool _isFeatureFile(String node) => featureRootOf(node) != null;

bool _isFlowApp(String node) => node == _flowAppPath;

bool _isRobot(String path) => path.startsWith(_robotsRoot);

List<Finding> flowRobotFindings(
  ImportGraph graph, {
  required Set<String>? selected,
}) {
  final features = graph.keys.map(featureRootOf).nonNulls.toSet().toList()
    ..sort();
  return [
    for (final feature in features) ?_coverageFinding(graph, feature, selected),
    ..._reachFindings(graph, features, selected),
  ];
}

bool _concerns(String feature, Set<String>? selected) =>
    selected == null ||
    selected.any((path) => _isRobot(path) || featureRootOf(path) == feature);

Finding? _coverageFinding(
  ImportGraph graph,
  String feature,
  Set<String>? selected,
) {
  if (!_concerns(feature, selected)) return null;
  final robot = _robotOf(feature);
  final imports = graph[robot];
  if (imports == null) return _uncovered(robot, '$feature has no robot');
  if (imports.any((edge) => featureRootOf(edge.target) == feature)) return null;
  return _uncovered(robot, 'no direct import of $feature');
}

Finding _uncovered(String robot, String detail) =>
    flowRobotRule.at(robot, _fileStartLine, detail: detail);

List<Finding> _reachFindings(
  ImportGraph graph,
  List<String> features,
  Set<String>? selected,
) {
  final reach = ImportReach(
    graph,
    selected,
    stopsAt: _isFeatureFile,
    skips: _isFlowApp,
  );
  final robots = graph.keys.where(_isRobot).toList()..sort();
  return [
    for (final robot in robots)
      for (final feature in features)
        if (_robotOf(feature) != robot)
          ?_reachFinding(graph, reach, robot, feature),
  ];
}

Finding? _reachFinding(
  ImportGraph graph,
  ImportReach reach,
  String robot,
  String feature,
) {
  final chain = reach.chainTo(robot, (node) => featureRootOf(node) == feature);
  if (chain == null) return null;
  return chainFinding(flowRobotRule, graph, chain);
}

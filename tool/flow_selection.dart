import 'dart_imports.dart';
import 'flow_shards.dart';
import 'integration_plan.dart';
import 'repo_files.dart';
import 'ui_units.dart';

const _integrationRoot = 'app/integration_test';
const flowAppPath = '$_integrationRoot/support/flow_app.dart';
const _driverPath = 'app/$flowDriverPath';
const _appLibRoot = 'app/lib/';

const _sharedReason = 'is shared code';
const _featureReason = 'is in a feature this group covers';
const _reachedReason = "is reached by this group's flows";
const _coreReason = 'is outside every feature and the core flows reach it';
const _uncoveredReason = 'is used by the app and no flow group covers it';

String _flowPath(FlowGroup group) => '$_integrationRoot/flows/${group.file}';

String _unitOf(String path) => featureRootOf(path) ?? path;

bool _isAppLib(String path) => path.startsWith(_appLibRoot);

bool _isFlowCode(String path) => path.startsWith('$_integrationRoot/');

Map<String, String> explained(Iterable<String> groups, String reason) => {
  for (final group in groups) group: reason,
};

class FlowSelection {
  FlowSelection(this._files, this._buildGraph);

  final RepoFiles _files;
  final Map<String, Set<String>> Function() _buildGraph;

  late final Map<String, Set<String>> _graph = _checkedGraph();
  late final Map<String, List<String>> _featureFiles = _filesByFeature();
  late final Set<String> _shared = _sharedFiles();
  late final Set<String> _appUnits = _unitsFrom(flowAppPath, _targets);
  late final Map<String, Set<String>> _groupUnits = {
    for (final MapEntry(:key, :value) in flowGroups.entries)
      key: _unitsFrom(_flowPath(value), _groupTargets),
  };

  Map<String, String> groupsFor(String path) {
    if (_shared.contains(path)) return _core(path, _sharedReason);
    final unit = _unitOf(path);
    final reaching = [
      for (final MapEntry(:key, :value) in _groupUnits.entries)
        if (value.contains(unit)) key,
    ];
    final isFeature = unit != path;
    final isCommon = !isFeature && !_isFlowCode(path);
    if (isCommon && reaching.contains(coreGroup)) {
      return _core(path, _coreReason);
    }
    final reason = isFeature ? _featureReason : _reachedReason;
    if (reaching.isNotEmpty) return _because(reaching, path, reason);
    if (!_appUnits.contains(unit)) return const {};
    return _core(path, _uncoveredReason);
  }

  Set<String> _unitsFrom(
    String entry,
    Iterable<String> Function(String path) targets,
  ) => reachableFrom([entry], targets).map(_unitOf).toSet();

  Map<String, String> _because(
    Iterable<String> groups,
    String path,
    String reason,
  ) => explained(groups, '`$path` $reason');

  Map<String, String> _core(String path, String reason) =>
      _because(const [coreGroup], path, reason);

  Map<String, Set<String>> _checkedGraph() {
    final entries = [
      flowAppPath,
      _driverPath,
      ...flowGroups.values.map(_flowPath),
    ];
    final missing = entries.where((path) => _files.read(path) == null);
    if (missing.isEmpty) return _buildGraph();
    throw StateError('Flow selection cannot find ${missing.join(', ')}');
  }

  Map<String, List<String>> _filesByFeature() {
    final features = <String, List<String>>{};
    for (final path in _graph.keys) {
      final feature = featureRootOf(path);
      if (feature != null) (features[feature] ??= []).add(path);
    }
    return features;
  }

  Set<String> _sharedFiles() {
    final appImports = _outsideFeatures(flowAppPath).where(_isAppLib);
    return reachableFrom([...appImports, _driverPath], _outsideFeatures);
  }

  Iterable<String> _targets(String path) => _graph[path] ?? const <String>{};

  Iterable<String> _outsideFeatures(String path) =>
      _targets(path).where((target) => featureRootOf(target) == null);

  Iterable<String> _groupTargets(String path) {
    final targets = path == flowAppPath
        ? _targets(path).where((target) => !_isAppLib(target))
        : _targets(path);
    return targets.expand(_withItsFeature);
  }

  List<String> _withItsFeature(String path) => [
    path,
    ...?_featureFiles[featureRootOf(path)],
  ];
}

import 'dart_imports.dart';
import 'flow_shards.dart';
import 'integration_plan.dart';
import 'repo_files.dart';
import 'ui_units.dart';

const _integrationRoot = 'app/integration_test';
const _flowAppPath = '$_integrationRoot/support/flow_app.dart';
const _driverPath = 'app/$flowDriverPath';
const _appLibRoot = 'app/lib/';

const _sharedReason = 'is shared code';
const _featureReason = 'is in a feature this group covers';
const _reachedReason = "is reached by this group's flows";
const _uncoveredReason = 'is used by the app and no flow group covers it';

String _flowPath(FlowGroup group) => '$_integrationRoot/flows/${group.file}';

bool _isAppLib(String path) => path.startsWith(_appLibRoot);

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
  late final Set<String> _appUsed = reachableFrom([_flowAppPath], _targets);
  late final Set<String?> _appFeatures = _appUsed.map(featureRootOf).toSet();
  late final Map<String, Set<String>> _reach = {
    for (final MapEntry(:key, :value) in flowGroups.entries)
      key: reachableFrom([_flowPath(value)], _groupTargets),
  };
  late final Map<String, Set<String?>> _reachedFeatures = {
    for (final MapEntry(:key, :value) in _reach.entries)
      key: value.map(featureRootOf).toSet(),
  };

  Map<String, String> groupsFor(String path) {
    if (_shared.contains(path)) return _everyGroup(path, _sharedReason);
    final feature = featureRootOf(path);
    if (feature != null) return _featureGroups(path, feature);
    final reaching = [
      for (final MapEntry(:key, :value) in _reach.entries)
        if (value.contains(path)) key,
    ];
    if (reaching.isNotEmpty) return _because(reaching, path, _reachedReason);
    if (!_appUsed.contains(path)) return const {};
    return _everyGroup(path, _uncoveredReason);
  }

  Map<String, String> _featureGroups(String path, String feature) {
    final covering = [
      for (final MapEntry(:key, :value) in _reachedFeatures.entries)
        if (value.contains(feature)) key,
    ];
    if (covering.isNotEmpty) return _because(covering, path, _featureReason);
    if (!_appFeatures.contains(feature)) return const {};
    return _everyGroup(path, _uncoveredReason);
  }

  Map<String, String> _because(
    Iterable<String> groups,
    String path,
    String reason,
  ) => explained(groups, '`$path` $reason');

  Map<String, String> _everyGroup(String path, String reason) =>
      _because(flowGroups.keys, path, reason);

  Map<String, Set<String>> _checkedGraph() {
    final entries = [
      _flowAppPath,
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
    final appImports = _outsideFeatures(_flowAppPath).where(_isAppLib);
    return reachableFrom([...appImports, _driverPath], _outsideFeatures);
  }

  Iterable<String> _targets(String path) => _graph[path] ?? const <String>{};

  Iterable<String> _outsideFeatures(String path) =>
      _targets(path).where((target) => featureRootOf(target) == null);

  Iterable<String> _groupTargets(String path) {
    final targets = path == _flowAppPath
        ? _targets(path).where((target) => !_isAppLib(target))
        : _targets(path);
    return targets.expand(_withItsFeature);
  }

  List<String> _withItsFeature(String path) => [
    path,
    ...?_featureFiles[featureRootOf(path)],
  ];
}

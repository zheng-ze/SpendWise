import 'package:test/test.dart';

import '../dart_imports.dart';
import '../flow_selection.dart';
import '../flow_shards.dart';
import '../repo_packages.dart';
import '../ui_units.dart';

import 'support/repository_files.dart';

const _files = RepositoryFiles();
const _appLib = 'app/lib/';
const _main = '${_appLib}main.dart';
const _importer = '${_appLib}import/';
const List<String> _importerGroups = [coreGroup, 'imports'];

const List<String> _namedSharedFiles = [
  _main,
  '${_appLib}boot/app_bindings.dart',
  '${_appLib}boot/save_state.dart',
  '${_appLib}ledger/ledger.dart',
  '${_appLib}ui/shell/app_shell.dart',
  '${_appLib}ui/money/money_flow.dart',
  '${_appLib}persistence/store/drift_ledger_store.dart',
];

final Map<String, Set<String>> _graph = dependencyGraph(
  repoPackages(_files.read),
  _files,
);
final FlowSelection _selection = FlowSelection(_files, () => _graph);
final Set<String> _everyGroup = flowGroups.keys.toSet();

Set<String> _groups(String path) => _selection.groupsFor(path).keys.toSet();

Iterable<String> _targets(String path) => _graph[path] ?? const <String>{};

Iterable<String> _outsideFeatures(String path) =>
    _targets(path).where((target) => featureRootOf(target) == null);

bool _isAppLib(String path) => path.startsWith(_appLib);

List<String> _appLibFiles(Iterable<String> paths) =>
    paths.where(_isAppLib).toList()..sort();

String _described(String path) => '$path selects ${_groups(path).toList()}';

List<String> _offenders(
  Iterable<String> paths,
  bool Function(Set<String> groups) accepted,
) => [
  for (final path in paths)
    if (!accepted(_groups(path))) _described(path),
];

bool _isNarrow(Set<String> groups) =>
    groups.isNotEmpty && groups.length < _everyGroup.length;

bool _isOnlyCore(Set<String> groups) =>
    groups.length == 1 && groups.contains(coreGroup);

void main() {
  test('every feature file selects some groups and fewer than all', () {
    final paths = _graph.keys.where((path) => featureRootOf(path) != null);

    expect(paths, isNotEmpty);
    expect(_offenders(paths, _isNarrow), isEmpty);
  });

  test('every importer file selects only the core and imports groups', () {
    final paths = _graph.keys.where((path) => path.startsWith(_importer));

    expect(paths, isNotEmpty);
    expect(
      {for (final path in paths) path: _groups(path).toList()},
      {for (final path in paths) path: _importerGroups},
    );
  });

  test('every other group is selected by a feature file', () {
    final features = _graph.keys.where((path) => featureRootOf(path) != null);
    final selected = features.expand(_groups).toSet();

    expect(selected, containsAll(_everyGroup.difference({coreGroup})));
  });

  test('every app/lib file the app uses selects a group', () {
    final paths = _appLibFiles(reachableFrom([flowAppPath], _targets));

    expect(paths, isNotEmpty);
    expect(_offenders(paths, (groups) => groups.isNotEmpty), isEmpty);
  });

  test('code reached from main.dart outside features selects only core', () {
    final paths = _appLibFiles(reachableFrom([_main], _outsideFeatures));

    expect(paths, containsAll(_namedSharedFiles));
    expect(_offenders(paths, _isOnlyCore), isEmpty);
  });
}

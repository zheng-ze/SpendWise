import 'line_matches.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const dartExtension = '.dart';
const packagePrefix = 'package:';
const sourceDirectories = [
  'lib',
  'test',
  'integration_test',
  'test_driver',
  'tool',
  'bin',
];
const _dartPrefix = 'dart:';
final _directive = RegExp(
  r"^[ \t]*(?:import|export)\s+'([^']+)'((?:\s+if\s*\([^)]*\)\s*'[^']+')*)",
  multiLine: true,
);
final _partDirective = RegExp(r"^[ \t]*part\s+'([^']+)'", multiLine: true);
final _configuredUri = RegExp(r"if\s*\([^)]*\)\s*'([^']+)'");

typedef DirectiveUri = ({int line, String uri});

List<DirectiveUri> importUris(String text) => [
  for (final (:line, :match) in matchesWithLines(text, _directive))
    for (final uri in _urisOf(match)) (line: line, uri: uri),
];

List<String> _urisOf(RegExpMatch directive) => [
  directive.group(1)!,
  for (final configured in _configuredUri.allMatches(directive.group(2)!))
    configured.group(1)!,
];

List<String> partUris(String text) => [
  for (final match in _partDirective.allMatches(text)) match.group(1)!,
];

String? resolveUri(String uri, String from, Map<String, RepoPackage> byName) {
  if (uri.startsWith(_dartPrefix)) return null;
  if (!uri.startsWith(packagePrefix)) {
    return normalizePath('${from.substring(0, from.lastIndexOf('/'))}/$uri');
  }
  final rest = uri.substring(packagePrefix.length);
  final slash = rest.indexOf('/');
  if (slash < 0) return null;
  final package = byName[rest.substring(0, slash)];
  if (package == null) return null;
  return normalizePath('${package.libPath}/${rest.substring(slash + 1)}');
}

Set<String> _targetsOf(
  String path,
  String text,
  Map<String, RepoPackage> byName,
) {
  final uris = [
    for (final directive in importUris(text)) directive.uri,
    ...partUris(text),
  ];
  return {for (final uri in uris) ?resolveUri(uri, path, byName)};
}

Iterable<String> dartFilesUnder(RepoFiles files, String root) =>
    files.under(root).where((path) => path.endsWith(dartExtension));

Iterable<String> sourceFiles(RepoPackage package, RepoFiles files) => [
  for (final directory in sourceDirectories)
    ...dartFilesUnder(files, '${package.path}/$directory'),
];

Map<String, Set<String>> dependencyGraph(
  List<RepoPackage> packages,
  RepoFiles files,
) {
  final byName = {for (final package in packages) package.name: package};
  return {
    for (final package in packages)
      for (final file in sourceFiles(package, files))
        file: _targetsOf(file, files.read(file) ?? '', byName),
  };
}

Set<String> reachableFrom(
  Iterable<String> roots,
  Iterable<String> Function(String path) next,
) {
  final found = {...roots};
  final pending = [...found];
  while (pending.isNotEmpty) {
    final targets = next(pending.removeLast());
    pending.addAll(targets.where(found.add).toList());
  }
  return found;
}

Set<String> importClosure(
  Iterable<String> roots,
  List<RepoPackage> packages,
  RepoFiles files, {
  String? skip,
}) {
  final byName = {for (final package in packages) package.name: package};
  return reachableFrom(
    roots,
    (path) => _targetsOf(path, files.read(path) ?? '', byName)..remove(skip),
  );
}

Set<String> dependentsOf(Set<String> changed, Map<String, Set<String>> graph) {
  final importers = <String, List<String>>{};
  for (final MapEntry(key: file, value: targets) in graph.entries) {
    for (final target in targets) {
      (importers[target] ??= []).add(file);
    }
  }
  return reachableFrom(changed, (path) => importers[path] ?? const <String>[]);
}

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
const _newline = '\n';
final _directive = RegExp(
  r"^[ \t]*(?:import|export)\s+'([^']+)'((?:\s+if\s*\([^)]*\)\s*'[^']+')*)",
  multiLine: true,
);
final _partDirective = RegExp(r"^[ \t]*part\s+'([^']+)'", multiLine: true);
final _configuredUri = RegExp(r"if\s*\([^)]*\)\s*'([^']+)'");

typedef DirectiveUri = ({int line, String uri});

List<DirectiveUri> importUris(String text) {
  final found = <DirectiveUri>[];
  var line = 1;
  var scanned = 0;
  for (final match in _directive.allMatches(text)) {
    line += _newline.allMatches(text.substring(scanned, match.start)).length;
    scanned = match.start;
    final uris = [
      match.group(1)!,
      for (final configured in _configuredUri.allMatches(match.group(2)!))
        configured.group(1)!,
    ];
    found.addAll([for (final uri in uris) (line: line, uri: uri)]);
  }
  return found;
}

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

Iterable<String> _sourceFiles(RepoPackage package, RepoFiles files) => [
  for (final directory in sourceDirectories)
    ...files
        .under('${package.path}/$directory')
        .where((path) => path.endsWith(dartExtension)),
];

Map<String, Set<String>> dependencyGraph(
  List<RepoPackage> packages,
  RepoFiles files,
) {
  final byName = {for (final package in packages) package.name: package};
  return {
    for (final package in packages)
      for (final file in _sourceFiles(package, files))
        file: _targetsOf(file, files.read(file) ?? '', byName),
  };
}

Set<String> dependentsOf(Set<String> changed, Map<String, Set<String>> graph) {
  final importers = <String, List<String>>{};
  for (final MapEntry(key: file, value: targets) in graph.entries) {
    for (final target in targets) {
      (importers[target] ??= []).add(file);
    }
  }
  final found = {...changed};
  final pending = [...changed];
  while (pending.isNotEmpty) {
    final next = importers[pending.removeLast()] ?? const <String>[];
    pending.addAll(next.where(found.add).toList());
  }
  return found;
}

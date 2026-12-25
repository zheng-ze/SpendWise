import 'dart:convert';
import 'dart:io';

const _packagesFile = 'tool/packages.txt';
const pubspecFileName = 'pubspec.yaml';
const _commentMarker = '#';
final _packageName = RegExp(r'^name:\s*(\S+)', multiLine: true);

class RepoPackage {
  const RepoPackage({required this.path, required this.name});

  final String path;
  final String name;

  String get pubspecPath => '$path/$pubspecFileName';
  String get libPath => '$path/lib';
}

String normalizePath(String path) {
  final parts = <String>[];
  for (final part in path.split('/')) {
    if (part == '..' && parts.isNotEmpty && parts.last != '..') {
      parts.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      parts.add(part);
    }
  }
  return parts.join('/');
}

List<RepoPackage> repoPackages(String? Function(String path) read) {
  final listing = read(_packagesFile) ?? '';
  final packages = <RepoPackage>[];
  for (final line in const LineSplitter().convert(listing)) {
    if (line.isEmpty || line.startsWith(_commentMarker)) continue;
    final path = line.split(' ').first;
    final pubspec = read('$path/$pubspecFileName');
    if (pubspec == null) continue;
    final name = _packageName.firstMatch(pubspec);
    if (name != null) {
      packages.add(RepoPackage(path: path, name: name.group(1)!));
    }
  }
  return packages;
}

const _skippedDirectories = {'build', '.dart_tool', 'coverage', '.git'};

Iterable<String> walkFiles(Directory directory) sync* {
  if (!directory.existsSync()) return;
  for (final entity in directory.listSync(followLinks: false)) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (entity is Directory && !_skippedDirectories.contains(name)) {
      yield* walkFiles(entity);
    } else if (entity is File) {
      yield entity.path;
    }
  }
}

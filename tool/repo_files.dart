import 'dart:convert';
import 'dart:io';

import 'git_changed.dart';
import 'repo_packages.dart';

abstract interface class RepoFiles {
  String? read(String path);

  List<int>? bytes(String path);

  Iterable<String> under(String root);
}

final class DiskFiles implements RepoFiles {
  const DiskFiles();

  @override
  String? read(String path) {
    final file = File(path);
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  @override
  List<int>? bytes(String path) {
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    if (type != FileSystemEntityType.file) return null;
    return File(path).readAsBytesSync();
  }

  @override
  Iterable<String> under(String root) => walkFiles(Directory(root));
}

final class IndexFiles implements RepoFiles {
  late final Set<String> _staged = stagedRegularFiles();
  late final Set<String> _differing = unstagedFiles().toSet();

  @override
  String? read(String path) {
    if (!_staged.contains(path)) return null;
    if (_differing.contains(path)) return utf8.decode(stagedBytes(path));
    return File(path).readAsStringSync();
  }

  @override
  List<int>? bytes(String path) =>
      _staged.contains(path) ? stagedBytes(path) : null;

  @override
  Iterable<String> under(String root) =>
      _staged.where((path) => path.startsWith('$root/'));
}

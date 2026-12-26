import 'dart:convert';

import '../../repo_files.dart';

final class MemoryFiles implements RepoFiles {
  const MemoryFiles(this.contents);

  final Map<String, String> contents;

  @override
  String? read(String path) => contents[path];

  @override
  List<int>? bytes(String path) {
    final text = contents[path];
    return text == null ? null : utf8.encode(text);
  }

  @override
  Iterable<String> under(String root) =>
      contents.keys.where((path) => path.startsWith('$root/'));
}

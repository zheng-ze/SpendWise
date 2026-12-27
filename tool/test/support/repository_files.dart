import '../../repo_files.dart';

const repositoryRoot = '..';

final class RepositoryFiles implements RepoFiles {
  const RepositoryFiles();

  static const _disk = DiskFiles();
  static const _prefix = '$repositoryRoot/';

  @override
  String? read(String path) => _disk.read('$_prefix$path');

  @override
  List<int>? bytes(String path) => _disk.bytes('$_prefix$path');

  @override
  Iterable<String> under(String root) => [
    for (final path in _disk.under('$_prefix$root'))
      path.substring(_prefix.length),
  ];
}

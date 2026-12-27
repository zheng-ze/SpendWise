import 'dart:io';

import 'package:test/test.dart';

const _repositoryVariables = {'GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE'};
const _isolatedGit = [
  '-c',
  'user.name=t',
  '-c',
  'user.email=t@example.invalid',
  '-c',
  'commit.gpgsign=false',
  '-c',
  'core.hooksPath=/dev/null',
];

Directory temporaryDirectory(String name) {
  final directory = Directory.systemTemp.createTempSync(name);
  addTearDown(() => directory.deleteSync(recursive: true));
  return directory;
}

Future<ProcessResult> _runIn(
  Directory directory,
  String executable,
  List<String> arguments, {
  Map<String, String> added = const {},
}) {
  final environment = {...Platform.environment, ...added}
    ..removeWhere((name, _) => _repositoryVariables.contains(name));
  return Process.run(
    executable,
    arguments,
    workingDirectory: directory.path,
    environment: environment,
    includeParentEnvironment: false,
  );
}

Future<void> git(Directory repo, List<String> arguments) async {
  final result = await _runIn(repo, 'git', [..._isolatedGit, ...arguments]);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
}

Future<ProcessResult> runCli(
  String cli,
  Directory repo,
  List<String> arguments, {
  Map<String, String> environment = const {},
}) => _runIn(repo, 'dart', [cli, ...arguments], added: environment);

void writeFile(Directory repo, String path, String content) {
  final file = File('${repo.path}/$path');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

void writeFiles(Directory repo, Map<String, String> files) {
  for (final entry in files.entries) {
    writeFile(repo, entry.key, entry.value);
  }
}

Future<Directory> indexedRepo(String name, Map<String, String> files) async {
  final repo = temporaryDirectory(name);
  writeFiles(repo, files);
  await git(repo, ['init', '-q']);
  await git(repo, ['add', '-A', '-f']);
  return repo;
}

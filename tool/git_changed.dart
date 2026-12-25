import 'dart:io';

const gitFailureExitCode = 2;

final class GitFailure implements Exception {
  const GitFailure(this.message);

  final String message;
}

String _git(List<String> arguments) {
  final result = Process.runSync('git', [
    '-c',
    'core.quotePath=false',
    ...arguments,
  ]);
  if (result.exitCode != 0) {
    throw GitFailure('git ${arguments.join(' ')} failed: ${result.stderr}');
  }
  return result.stdout as String;
}

bool _refExists(String ref) =>
    Process.runSync('git', ['rev-parse', '-q', '--verify', ref]).exitCode == 0;

bool _isMerging() => _refExists('MERGE_HEAD');

List<String> _lines(String output) =>
    output.split('\n').where((line) => line.isNotEmpty).toList();

String _filter({required bool includeDeleted}) =>
    includeDeleted ? '--diff-filter=ACDMR' : '--diff-filter=ACMR';

List<String> filesChangedSince(String base, {bool includeDeleted = false}) =>
    _lines(
      _git([
        'diff',
        '--name-only',
        _filter(includeDeleted: includeDeleted),
        '$base...HEAD',
      ]),
    );

List<String> stagedFiles({bool includeDeleted = false}) => _lines(
  _git([
    'diff',
    '--cached',
    '--name-only',
    _filter(includeDeleted: includeDeleted),
    if (_isMerging()) 'MERGE_HEAD',
  ]),
);

List<String> trackedFiles() => _lines(_git(['ls-files']));

List<String> trackedIgnoredFiles() => _lines(
  _git(['ls-files', '-c', '-i', '--exclude-per-directory=.gitignore']),
);

Set<String> stagedRegularFiles() => {
  for (final line in _lines(_git(['ls-files', '-s'])))
    if (line.startsWith('100')) line.substring(line.indexOf('\t') + 1),
};

List<int> stagedBytes(String path) {
  final result = Process.runSync('git', [
    'show',
    ':$path',
  ], stdoutEncoding: null);
  final output = result.stdout;
  if (result.exitCode != 0 || output is! List<int>) {
    throw GitFailure('git show :$path failed: ${result.stderr}');
  }
  return output;
}

const _defaultBranchRef = 'origin/main';

List<String> alteredPaths(List<String> range, List<String> paths) => _lines(
  _git(['diff', '--name-only', '--diff-filter=MDR', ...range, '--', ...paths]),
);

List<String> alteredSinceDefaultBranch(List<String> paths) {
  if (!_refExists(_defaultBranchRef)) return const [];
  final mergeBase = _git(['merge-base', _defaultBranchRef, 'HEAD']).trim();
  return alteredPaths([mergeBase], paths);
}

import 'dart:io';

const gitFailureExitCode = 2;

final class GitFailure implements Exception {
  const GitFailure(this.message);

  final String message;
}

String _git(List<String> arguments) {
  final result = Process.runSync('git', arguments);
  if (result.exitCode != 0) {
    throw GitFailure('git ${arguments.join(' ')} failed: ${result.stderr}');
  }
  return result.stdout as String;
}

bool _isMerging() =>
    Process.runSync('git', [
      'rev-parse',
      '-q',
      '--verify',
      'MERGE_HEAD',
    ]).exitCode ==
    0;

List<String> _lines(String output) =>
    output.split('\n').where((line) => line.isNotEmpty).toList();

List<String> filesChangedSince(String base) =>
    _lines(_git(['diff', '--name-only', '--diff-filter=ACMR', '$base...HEAD']));

List<String> stagedFiles() => _lines(
  _git([
    'diff',
    '--cached',
    '--name-only',
    '--diff-filter=ACMR',
    if (_isMerging()) 'MERGE_HEAD',
  ]),
);

const _defaultBranchRef = 'origin/main';

bool _refExists(String ref) =>
    Process.runSync('git', ['rev-parse', '-q', '--verify', ref]).exitCode == 0;

List<String> _alteredPaths(List<String> range, List<String> paths) => _lines(
  _git(['diff', '--name-only', '--diff-filter=MDR', ...range, '--', ...paths]),
);

List<String> alteredSince(String base, List<String> paths) =>
    _alteredPaths(['$base...HEAD'], paths);

List<String> alteredInStaged(List<String> paths) =>
    _alteredPaths(['--cached'], paths);

List<String> alteredSinceDefaultBranch(List<String> paths) {
  if (!_refExists(_defaultBranchRef)) return const [];
  final mergeBase = _git(['merge-base', _defaultBranchRef, 'HEAD']).trim();
  return _alteredPaths([mergeBase], paths);
}

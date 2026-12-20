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

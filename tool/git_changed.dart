import 'dart:io';

const gitFailureExitCode = 2;

String _git(List<String> arguments) {
  final result = Process.runSync('git', arguments);
  if (result.exitCode != 0) {
    stderr.writeln('git ${arguments.join(' ')} failed: ${result.stderr}');
    exit(gitFailureExitCode);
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

/// Files added, copied, modified or renamed since the merge base with [base].
List<String> filesChangedSince(String base) =>
    _lines(_git(['diff', '--name-only', '--diff-filter=ACMR', '$base...HEAD']));

/// Files staged for commit. In a merge, files that match the merged-in side were edited elsewhere
/// and are left out.
List<String> stagedFiles() => _lines(
  _git([
    'diff',
    '--cached',
    '--name-only',
    '--diff-filter=ACMR',
    if (_isMerging()) 'MERGE_HEAD',
  ]),
);

import 'dart:convert';
import 'dart:io';

import 'ci_plan.dart';
import 'git_changed.dart';
import 'main_failure_report.dart';
import 'main_failure_results.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const _usage =
    'usage: dart tool/main_failures.dart --workflow quality|integration '
    '--base <ref> --results <folder> --summary <file> --attempt <number> '
    '[--sha <commit> --repository <owner/name> --run-url <url>]';
const _usageExitCode = 2;
const _failureExitCode = 1;
const _workflowFlag = '--workflow';
const _baseFlag = '--base';
const _resultsFlag = '--results';
const _summaryFlag = '--summary';
const _attemptFlag = '--attempt';
const _shaFlag = '--sha';
const _repositoryFlag = '--repository';
const _runUrlFlag = '--run-url';
const List<String> _requiredFlags = [
  _workflowFlag,
  _baseFlag,
  _resultsFlag,
  _summaryFlag,
  _attemptFlag,
];
const List<String> _commentFlags = [_shaFlag, _repositoryFlag, _runUrlFlag];
const _noPullRequest =
    'No merged pull request was found for this commit, so no comment was '
    'posted.';

typedef CommentTarget = ({String sha, String repository, String runUrl});

class _Options {
  const _Options({
    required this.workflow,
    required this.base,
    required this.results,
    required this.summary,
    required this.attempt,
    required this.target,
  });

  final Workflow workflow;
  final String base;
  final String results;
  final String summary;
  final int attempt;
  final CommentTarget? target;
}

final class GhFailure implements Exception {
  const GhFailure(this.message);

  final String message;
}

CommentTarget? _commentTarget(Map<String, String> values) {
  final given = _commentFlags.where(values.containsKey);
  if (given.isEmpty) return null;
  if (given.length != _commentFlags.length) {
    throw FormatException('Give all of ${_commentFlags.join(', ')} or none');
  }
  return (
    sha: values[_shaFlag]!,
    repository: values[_repositoryFlag]!,
    runUrl: values[_runUrlFlag]!,
  );
}

_Options _parse(List<String> arguments) {
  final values = parseFlags(arguments, {..._requiredFlags, ..._commentFlags});
  final missing = _requiredFlags.where((flag) => !values.containsKey(flag));
  if (missing.isNotEmpty) {
    throw FormatException('Missing ${missing.join(', ')}');
  }
  final workflow = workflowNamed(values[_workflowFlag]);
  if (workflow == Workflow.security) {
    throw const FormatException('Security has no results to report');
  }
  return _Options(
    workflow: workflow,
    base: values[_baseFlag]!,
    results: values[_resultsFlag]!,
    summary: values[_summaryFlag]!,
    attempt: int.parse(values[_attemptFlag]!),
    target: _commentTarget(values),
  );
}

String _textOf(String path) {
  try {
    return utf8.decode(File(path).readAsBytesSync(), allowMalformed: true);
  } on FileSystemException {
    return '';
  }
}

Map<String, AttemptResults> _readResults(String folder) {
  final directory = Directory(folder);
  if (!directory.existsSync()) return const {};
  final names = [
    for (final entry in directory.listSync()) entry.uri.pathSegments.last,
  ];
  return {
    for (final MapEntry(key: job, value: file) in latestResultFiles(
      names,
    ).entries)
      job: (text: _textOf('$folder/${file.name}'), attempt: file.attempt),
  };
}

Object? _api(List<String> arguments) {
  final command = ['api', ...arguments];
  final result = Process.runSync(
    'gh',
    command,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  final failed = 'gh ${command.join(' ')} failed';
  if (result.exitCode != 0) throw GhFailure('$failed: ${result.stderr}');
  try {
    return jsonDecode('${result.stdout}');
  } on FormatException {
    throw GhFailure('$failed: the answer is not JSON');
  }
}

void _send(String method, String endpoint, String body) {
  final directory = Directory.systemTemp.createTempSync('main_failures');
  try {
    final input = File('${directory.path}/comment.json')
      ..writeAsStringSync(jsonEncode({'body': body}));
    _api(['--method', method, endpoint, '--input', input.path]);
  } finally {
    directory.deleteSync(recursive: true);
  }
}

void _postComment(
  Report report,
  _Options options,
  CommentTarget target,
  int number,
) {
  final repository = 'repos/${target.repository}';
  final comments = '$repository/issues/$number/comments';
  final existing = ownComment(_api(['--paginate', '--slurp', comments]));
  final workflow = options.workflow;
  final section = commentSection(
    report.skipped,
    workflow,
    runUrl: target.runUrl,
  );
  final body = mergedComment(existing?.body, workflow, section);
  if (existing == null) return _send('POST', comments, body);
  _send('PATCH', '$repository/issues/comments/${existing.id}', body);
}

void _appendTo(String path, String text) =>
    File(path).writeAsStringSync('$text\n', mode: FileMode.append);

void _comment(Report report, _Options options) {
  final target = options.target;
  if (target == null || report.skipped.isEmpty) return;
  final commit = 'repos/${target.repository}/commits/${target.sha}';
  final number = mergedPullRequest(_api(['$commit/pulls']), sha: target.sha);
  if (number == null) return _appendTo(options.summary, _noPullRequest);
  _postComment(report, options, target, number);
}

Report _report(_Options options, List<RepoPackage> packages) {
  const files = DiskFiles();
  CiPlan plan(Set<String>? changed) =>
      planFor(changed: changed, packages: packages, files: files);
  final changed = filesChangedSince(options.base, includeDeleted: true);
  return reportFor(
    jobs: expectedJobs(options.workflow, plan(null)),
    results: _readResults(options.results),
    prPlan: plan({...changed}),
    attempt: options.attempt,
  );
}

int _run(List<String> arguments) {
  final options = _parse(arguments);
  final packages = repoPackages(const DiskFiles().read);
  if (packages.isEmpty) {
    stderr.writeln('main_failures: no packages found; run from the root');
    return _failureExitCode;
  }
  final report = _report(options, packages);
  _appendTo(options.summary, summaryText(report, options.workflow));
  _comment(report, options);
  return 0;
}

void main(List<String> arguments) {
  try {
    exitCode = _run(arguments);
  } on FormatException catch (error) {
    stderr
      ..writeln(error.message)
      ..writeln(_usage);
    exitCode = _usageExitCode;
  } on GitFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = gitFailureExitCode;
  } on GhFailure catch (failure) {
    stderr.writeln(failure.message);
    exitCode = _failureExitCode;
  }
}

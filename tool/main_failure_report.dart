import 'dart:convert';

import 'ci_plan.dart';
import 'ci_rules.dart';
import 'integration_plan.dart';
import 'main_failure_results.dart';
import 'test_changed.dart';

const Map<String, String> _jobNames = {
  domainPath: 'domain',
  analysisPath: 'analysis',
  ocrPath: 'ocr',
  'tool': 'tool',
  'packages/spendwise_lints': 'lint-plugin',
};
const _appJobPrefix = 'app';
const _mergedBranch = 'main';
const _commentAuthor = 'github-actions[bot]';
const commentMarker = '<!-- main-failures -->';
const commentLineLimit = 20;
const _nothingNamed =
    'A job failed without naming a failed test or flow; see the run.';
const _commentIntro =
    'Each of these was skipped on the PR; may be flaky, or may have failed '
    'before this PR';
const _recalculated =
    'The selection was recalculated and is approximate if `main` moved after '
    'the PR ran.';
final _breaksCodeSpan = RegExp(r'[`\x00-\x1f\x7f]');

sealed class ExpectedJob {
  const ExpectedJob(this.name);

  final String name;

  JobResults parse(String text);
}

final class TestJob extends ExpectedJob {
  const TestJob(super.name, this.folder);

  final String folder;

  @override
  JobResults parse(String text) => parseTestResults(text, folder: folder);
}

final class FlowJob extends ExpectedJob {
  const FlowJob(super.name, this.platform);

  final FlowPlatform platform;

  @override
  JobResults parse(String text) => parseFlowResults(text, platform: platform);
}

List<ExpectedJob> expectedJobs(Workflow workflow, CiPlan mainPlan) {
  final outputs = mainPlan.outputs(workflow);
  return switch (workflow) {
    Workflow.quality => _testJobs(mainPlan, outputs['app-shards']!),
    Workflow.integration => _flowJobs(outputs['flow-matrix']!),
    Workflow.security => const [],
  };
}

List<Map<String, Object?>> _matrix(String json) =>
    (jsonDecode(json) as List<Object?>).cast<Map<String, Object?>>();

List<ExpectedJob> _testJobs(CiPlan plan, String appShards) => [
  for (final suite in suitesFor(plan))
    if (suite.folder != appPath)
      TestJob(_jobNames[suite.folder]!, suite.folder),
  for (final shard in _matrix(appShards))
    TestJob('$_appJobPrefix-${shard['index']}', appPath),
];

List<ExpectedJob> _flowJobs(String flowMatrix) => [
  for (final entry in _matrix(flowMatrix))
    FlowJob(
      '${entry['platform']}-${entry['shard']}',
      FlowPlatform.values.byName('${entry['platform']}'),
    ),
];

enum PrStatus {
  ran('ran on the PR'),
  skipped('skipped on the PR'),
  platformNotRun('platform not run on the PR');

  const PrStatus(this.label);

  final String label;
}

PrStatus statusOf(Failure failure, CiPlan prPlan) => switch (failure) {
  FailedTests() => _testStatus(failure, prPlan),
  FailedFlow() => _flowStatus(failure, prPlan),
};

PrStatus _testStatus(FailedTests failure, CiPlan prPlan) {
  final FailedTests(:folder, :file) = failure;
  final relative = file.substring(folder.length + 1);
  final ran = suitesFor(prPlan).any(
    (suite) =>
        suite.folder == folder &&
        (suite.files.isEmpty || suite.files.contains(relative)),
  );
  return ran ? PrStatus.ran : PrStatus.skipped;
}

PrStatus _flowStatus(FailedFlow failure, CiPlan prPlan) {
  final FailedFlow(:platform, :group) = failure;
  final planned = prPlan.flows.groups[platform] ?? const <String>{};
  if (planned.contains(group)) return PrStatus.ran;
  if (planned.isNotEmpty || reachedPlatforms.contains(platform)) {
    return PrStatus.skipped;
  }
  return PrStatus.platformNotRun;
}

class ReportedFailure {
  const ReportedFailure(this.failure, this.status, {this.fromAttempt});

  final Failure failure;
  final PrStatus status;
  final int? fromAttempt;
}

class Report {
  const Report({required this.failures, required this.unfinished});

  final List<ReportedFailure> failures;
  final List<String> unfinished;

  List<ReportedFailure> get skipped => [
    for (final reported in failures)
      if (reported.status == PrStatus.skipped) reported,
  ];
}

typedef AttemptResults = ({String text, int attempt});

Report reportFor({
  required List<ExpectedJob> jobs,
  required Map<String, AttemptResults> results,
  required CiPlan prPlan,
  required int attempt,
}) {
  final failures = <ReportedFailure>[];
  final unfinished = <String>[];
  for (final job in jobs) {
    final found = results[job.name];
    final parsed = found == null ? const JobResults() : job.parse(found.text);
    if (!parsed.finished) unfinished.add(job.name);
    final older = found != null && found.attempt < attempt;
    failures.addAll([
      for (final failure in parsed.failures)
        ReportedFailure(
          failure,
          statusOf(failure, prPlan),
          fromAttempt: older ? found.attempt : null,
        ),
    ]);
  }
  return Report(failures: failures, unfinished: unfinished);
}

String _codeSpan(String text) {
  final safe = text
      .replaceAll(_breaksCodeSpan, ' ')
      .replaceAll('<!--', '<! --');
  return '`$safe`';
}

String _describe(ReportedFailure reported) {
  final subject = switch (reported.failure) {
    FailedTests(:final file, count: 1) => '${_codeSpan(file)} (1 failed test)',
    FailedTests(:final file, :final count) =>
      '${_codeSpan(file)} ($count failed tests)',
    FailedFlow(:final name, :final platform) =>
      'flow ${_codeSpan(name)} on ${platform.name}',
  };
  final attempt = reported.fromAttempt;
  return attempt == null ? subject : '$subject (from attempt $attempt)';
}

String _title(Workflow workflow) => switch (workflow) {
  Workflow.quality => 'Quality',
  Workflow.integration => 'Integration',
  Workflow.security => 'Security',
};

String summaryText(Report report, Workflow workflow) {
  final Report(:failures, :unfinished) = report;
  final waiting = unfinished.map(_codeSpan).join(', ');
  return [
    '### ${_title(workflow)} failures on `main`',
    '',
    for (final reported in failures)
      '- ${_describe(reported)}: ${reported.status.label}',
    if (failures.isNotEmpty) ...['', _recalculated, ''],
    if (unfinished.isNotEmpty) 'Did not finish: $waiting',
    if (failures.isEmpty && unfinished.isEmpty) _nothingNamed,
    '',
  ].join('\n');
}

String _sectionStart(Workflow workflow) =>
    '<!-- main-failures:${workflow.name} -->';

String _sectionEnd(Workflow workflow) =>
    '<!-- /main-failures:${workflow.name} -->';

String commentSection(
  List<ReportedFailure> skipped,
  Workflow workflow, {
  required String runUrl,
}) {
  final left = skipped.length - commentLineLimit;
  return [
    _sectionStart(workflow),
    '#### ${_title(workflow)} failed on `main`',
    '',
    '$_commentIntro ([run]($runUrl)):',
    '',
    for (final reported in skipped.take(commentLineLimit))
      '- ${_describe(reported)}',
    if (left > 0) '- and $left more, listed in the run summary',
    _sectionEnd(workflow),
  ].join('\n');
}

String mergedComment(String? existing, Workflow workflow, String section) {
  if (existing == null) return '$commentMarker\n$section\n';
  final start = existing.indexOf(_sectionStart(workflow));
  final end = existing.indexOf(_sectionEnd(workflow));
  if (start < 0 || end < start) return '${existing.trimRight()}\n\n$section\n';
  final after = end + _sectionEnd(workflow).length;
  return existing.replaceRange(start, after, section);
}

int? mergedPullRequest(Object? pulls, {required String sha}) {
  final merged = [
    if (pulls is List<Object?>)
      for (final pull in pulls)
        if (pull case {
          'number': final int number,
          'merged_at': String(),
          'merge_commit_sha': final Object? commit,
          'base': {'ref': _mergedBranch},
        })
          (number: number, commit: commit),
  ];
  final exact = merged.where((pull) => pull.commit == sha).firstOrNull;
  return (exact ?? merged.firstOrNull)?.number;
}

typedef PostedComment = ({int id, String body});

PostedComment? ownComment(Object? pages) => [
  if (pages is List<Object?>)
    for (final page in pages.whereType<List<Object?>>())
      for (final comment in page)
        if (comment case {
          'id': final int id,
          'body': final String body,
          'user': {'login': _commentAuthor},
        } when body.contains(commentMarker))
          (id: id, body: body),
].firstOrNull;

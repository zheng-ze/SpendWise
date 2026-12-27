import 'package:test/test.dart';

import '../ci_plan.dart';
import '../integration_plan.dart';
import '../main_failure_report.dart';
import '../main_failure_results.dart';
import '../repo_packages.dart';

import 'support/memory_files.dart';

const _packages = [
  RepoPackage(path: 'packages/domain', name: 'domain'),
  RepoPackage(path: 'packages/analysis', name: 'analysis'),
  RepoPackage(path: 'packages/spendwise_lints', name: 'spendwise_lints'),
  RepoPackage(path: 'packages/ocr', name: 'ocr'),
  RepoPackage(path: 'app', name: 'spendwise'),
  RepoPackage(path: 'tool', name: 'spendwise_tool'),
];
const Map<String, String> _files = {
  'packages/domain/test/money_test.dart': '',
  'packages/analysis/test/summary_test.dart': '',
  'packages/ocr/test/ocr_test.dart': '',
  'app/lib/screen.dart': '',
  'app/test/screen_test.dart': "import '../lib/screen.dart';",
  'app/test/other_test.dart': '',
};
const _runUrl = 'https://example.invalid/run/1';
const _screen = FailedTests(
  folder: 'app',
  file: 'app/test/screen_test.dart',
  count: 1,
);

CiPlan _planFor(Set<String>? changed) => planFor(
  changed: changed,
  packages: _packages,
  files: const MemoryFiles(_files),
);

CiPlan _flowsOn(Set<FlowPlatform> platforms, List<String> groups) {
  final flows = FlowPlan()
    ..add(platforms, {for (final name in groups) name: ''});
  return CiPlan(
    reasons: const [],
    packages: const [],
    tests: const {},
    generatedCode: false,
    toolTests: false,
    lintPluginTests: false,
    domainTests: false,
    analysisTests: false,
    appCoverage: false,
    planFlows: () => flows,
    arm64: false,
    lockfileIntegrity: false,
  );
}

PrStatus _testStatus(String folder, String file, Set<String> changed) =>
    statusOf(
      FailedTests(folder: folder, file: file, count: 1),
      _planFor(changed),
    );

PrStatus _flowStatus(FlowPlatform platform, CiPlan plan) => statusOf(
  FailedFlow(platform: platform, group: 'entries', name: 'adds'),
  plan,
);

ReportedFailure _flow(String name, {PrStatus status = PrStatus.skipped}) =>
    ReportedFailure(
      FailedFlow(platform: FlowPlatform.linux, group: 'entries', name: name),
      status,
    );

String _section(List<ReportedFailure> skipped, Workflow workflow) =>
    commentSection(skipped, workflow, runUrl: _runUrl);

void main() {
  group('statusOf a test file', () {
    test('is ran when the PR selected it', () {
      expect(
        _testStatus('app', 'app/test/screen_test.dart', {
          'app/lib/screen.dart',
        }),
        PrStatus.ran,
      );
    });

    test('is skipped when the PR ran other files of the package', () {
      expect(
        _testStatus('app', 'app/test/other_test.dart', {'app/lib/screen.dart'}),
        PrStatus.skipped,
      );
    });

    test('is ran when the PR ran the package without naming files', () {
      expect(
        _testStatus(
          'packages/analysis',
          'packages/analysis/test/summary_test.dart',
          {'packages/analysis/lib/new.dart'},
        ),
        PrStatus.ran,
      );
    });

    test('is skipped when the PR did not run the package', () {
      expect(
        _testStatus('packages/ocr', 'packages/ocr/test/ocr_test.dart', {
          'docs/a.md',
        }),
        PrStatus.skipped,
      );
    });

    for (final (folder, ran, skipped) in [
      ('tool', 'tool/ci_plan.dart', 'docs/a.md'),
      (
        'packages/spendwise_lints',
        'packages/spendwise_lints/lib/a.dart',
        'tool/a.dart',
      ),
    ]) {
      test('of $folder follows whether the PR ran those tests', () {
        final file = '$folder/test/a_test.dart';

        expect(_testStatus(folder, file, {ran}), PrStatus.ran);
        expect(_testStatus(folder, file, {skipped}), PrStatus.skipped);
      });
    }
  });

  group('statusOf a flow', () {
    test('is ran when the PR had its group on the platform', () {
      final plan = _flowsOn({FlowPlatform.ios}, ['entries']);

      expect(_flowStatus(FlowPlatform.ios, plan), PrStatus.ran);
    });

    for (final platform in [
      FlowPlatform.android,
      FlowPlatform.windows,
      FlowPlatform.linux,
    ]) {
      test('is skipped on ${platform.name} when the PR ran no flow', () {
        expect(
          _flowStatus(platform, _flowsOn(const {}, const [])),
          PrStatus.skipped,
        );
      });
    }

    for (final platform in [FlowPlatform.ios, FlowPlatform.macos]) {
      test('has no ${platform.name} run when the PR had no group there', () {
        final plan = _flowsOn({FlowPlatform.android}, ['entries']);

        expect(_flowStatus(platform, plan), PrStatus.platformNotRun);
      });

      test('is skipped on ${platform.name} beside another group', () {
        final plan = _flowsOn({platform}, ['plans']);

        expect(_flowStatus(platform, plan), PrStatus.skipped);
      });
    }
  });

  group('reportFor', () {
    const jobs = [TestJob('app-0', 'app'), TestJob('tool', 'tool')];
    const failing = '''
{"suite":{"id":0,"path":"test/other_test.dart"},"type":"suite"}
{"test":{"id":1,"suiteID":0},"type":"testStart"}
{"testID":1,"result":"failure","type":"testDone"}
{"success":false,"type":"done"}''';

    Report report(Map<String, AttemptResults> results, {int attempt = 1}) =>
        reportFor(
          jobs: jobs,
          results: results,
          prPlan: _planFor({'app/lib/screen.dart'}),
          attempt: attempt,
        );

    test('lists an expected job without results as unfinished', () {
      final found = report({
        'app-0': (text: failing, attempt: 1),
        'unexpected': (text: failing, attempt: 1),
      });

      expect(found.unfinished, ['tool']);
      expect(found.skipped, hasLength(1));
      expect(found.failures.single.fromAttempt, isNull);
    });

    test('notes results from an earlier attempt', () {
      final found = report({'app-0': (text: failing, attempt: 1)}, attempt: 2);

      expect(found.failures.single.fromAttempt, 1);
    });
  });

  group('expectedJobs', () {
    test('names the jobs that the plan of main runs', () {
      final names = [
        for (final job in expectedJobs(Workflow.quality, _planFor(null)))
          job.name,
      ];

      expect(names, [
        'domain',
        'analysis',
        'ocr',
        'tool',
        'lint-plugin',
        'app-0',
      ]);
    });

    test('names each platform shard', () {
      final names = [
        for (final job in expectedJobs(Workflow.integration, _planFor(null)))
          job.name,
      ];

      expect(names, containsAll(['ios-1', 'android-3', 'linux-2']));
    });
  });

  group('summaryText', () {
    test('lists failures with their status and the unfinished jobs', () {
      const report = Report(
        failures: [
          ReportedFailure(
            FailedTests(folder: 'app', file: 'app/test/a_test.dart', count: 2),
            PrStatus.ran,
          ),
          ReportedFailure(_screen, PrStatus.skipped, fromAttempt: 1),
        ],
        unfinished: ['ocr'],
      );

      final text = summaryText(report, Workflow.quality);

      expect(
        text,
        contains('`app/test/a_test.dart` (2 failed tests): ran on the PR'),
      );
      expect(
        text,
        contains(
          '`app/test/screen_test.dart` (1 failed test) (from attempt 1): '
          'skipped on the PR',
        ),
      );
      expect(text, contains('approximate if `main` moved'));
      expect(text, contains('Did not finish: `ocr`'));
    });

    test('says when nothing is named', () {
      const report = Report(failures: [], unfinished: []);

      expect(
        summaryText(report, Workflow.quality),
        contains('A job failed without naming a failed test or flow'),
      );
    });

    test('names only the unfinished jobs when nothing else failed', () {
      const report = Report(failures: [], unfinished: ['ocr']);

      expect(
        summaryText(report, Workflow.quality),
        isNot(contains('without naming')),
      );
    });
  });

  group('the comment', () {
    test('keeps each name inside its code span', () {
      final section = _section([
        _flow('a`\n@someone <!-- /main-failures:integration -->'),
      ], Workflow.integration);

      expect(
        section,
        contains(
          '- flow `a  @someone <! -- /main-failures:integration -->` on linux',
        ),
      );
    });

    test('starts with the marker and links the run', () {
      final section = _section([_flow('adds')], Workflow.integration);

      final body = mergedComment(null, Workflow.integration, section);

      expect(body, startsWith(commentMarker));
      expect(body, contains('[run]($_runUrl)'));
      expect(
        body,
        contains(
          'skipped on the PR; may be flaky, or may have failed before this PR',
        ),
      );
    });

    test('replaces only the section of its own workflow', () {
      final quality = _section([_flow('quality flow')], Workflow.quality);
      final old = _section([_flow('old')], Workflow.integration);
      final fresh = _section([_flow('fresh')], Workflow.integration);
      final first = mergedComment(null, Workflow.quality, quality);
      final both = mergedComment(first, Workflow.integration, old);

      final body = mergedComment(both, Workflow.integration, fresh);

      expect(both, contains('quality flow'));
      expect(both, contains('old'));
      expect(body, contains('quality flow'));
      expect(body, contains('fresh'));
      expect(body, isNot(contains('`old`')));
      expect(commentMarker.allMatches(body), hasLength(1));
    });

    test('caps the list and counts the rest', () {
      final flows = [
        for (var i = 0; i < commentLineLimit + 3; i++) _flow('flow $i'),
      ];

      final section = _section(flows, Workflow.integration);

      expect('- flow `'.allMatches(section), hasLength(commentLineLimit));
      expect(section, contains('and 3 more'));
    });
  });

  group('mergedPullRequest', () {
    Map<String, Object?> pull(
      int number, {
      String base = 'main',
      String? mergedAt = '2026-01-01T00:00:00Z',
      String commit = 'other',
    }) => {
      'number': number,
      'merged_at': mergedAt,
      'merge_commit_sha': commit,
      'base': {'ref': base},
    };

    test('prefers the one merged as the pushed commit', () {
      final pulls = [pull(1), pull(2, commit: 'abc')];

      expect(mergedPullRequest(pulls, sha: 'abc'), 2);
    });

    test('takes the first one merged into main otherwise', () {
      final pulls = [
        pull(1, mergedAt: null),
        pull(2, base: 'release'),
        pull(3),
        pull(4),
      ];

      expect(mergedPullRequest(pulls, sha: 'abc'), 3);
    });

    test('finds none among unmerged pull requests', () {
      expect(mergedPullRequest([pull(1, mergedAt: null)], sha: 'abc'), isNull);
    });
  });

  group('ownComment', () {
    Map<String, Object?> comment(int id, String login, String body) => {
      'id': id,
      'body': body,
      'user': {'login': login},
    };

    test('needs both the marker and the bot author, on any page', () {
      final pages = [
        [
          comment(1, 'someone', commentMarker),
          comment(2, 'github-actions[bot]', 'coverage'),
        ],
        [comment(3, 'github-actions[bot]', '$commentMarker\nbody')],
      ];

      expect(ownComment(pages)?.id, 3);
    });

    test('finds none without such a comment', () {
      expect(ownComment(const <Object?>[]), isNull);
    });
  });
}

import 'dart:io';

import 'package:test/test.dart';

import '../convention_rules.dart';
import '../test_rules.dart';

import 'support/compiled_cli.dart';
import 'support/temp_repo.dart';

final String _cli = compileConventions();

const _fixtureDirectory = 'convention_fixtures';
const _outOfScopePath = 'docs/sample.dart';
const _legacyPath = 'app/lib/legacy.dart';
const _editedPath = 'app/lib/edited.dart';
const _thenCall = 'then';
const _violatingLine = 'load().$_thenCall((value) => use(value));\n';
const _cleanLine = 'final value = await load();\n';
const _mainBranch = 'main';
const _trackerPath = 'docs/BANNED.md';
const _analyzeScript = 'analyze_changed.sh';
const _snapshotPath = 'app/drift_schemas/drift_schema_v1.json';
const _nextSnapshotPath = 'app/drift_schemas/drift_schema_v2.json';
const _persistenceGroupKey = 'persistence';
const _migrationAlternative = 'add a new migration step';
const _packagesWithoutLibRoot = {'tool'};
const _allCodeRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
  'packages/spendwise_lints/lib/',
  'app/test/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
  'packages/test_support/test/',
  'packages/spendwise_lints/test/',
  'app/integration_test/',
];
const _allLibRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
  'packages/spendwise_lints/lib/',
];
const _allSourceRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'packages/',
];
const _domainAndAnalysisCodeRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/domain/test/',
  'packages/analysis/test/',
];
const _domainAndAnalysisRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
];
const _uiRoots = ['app/lib/ui/'];
const _layeredPackageRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
];
const _persistenceSeams = ['app/lib/boot/', 'app/lib/persistence/'];
const _widgetSeams = ['app/lib/ui/', 'app/lib/main.dart'];
const _flutterRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'packages/ocr/lib/',
  'packages/ocr/test/',
];
const _appLibRoots = ['app/lib/'];
const _allDartRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'app/tool/',
  'packages/',
  'tool/',
];
const _formatSeam = ['app/lib/ui/format/'];
const _none = <String>[];
const _sheetSeam = ['app/lib/ui/common/sheets/'];
const _themeSeam = ['app/lib/ui/theme/'];
const _seamRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
];
const _seamRootsWithoutOcr = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/test_support/lib/',
];
const _nativeConnectionSeam =
    'app/lib/persistence/database/database_connection_native.dart';
const _boundarySeams = [
  'app/lib/main.dart',
  'app/lib/boot/app_boot.dart',
  'app/lib/ledger/analysis_cache.dart',
  'app/lib/persistence/store/drift_store_scheduling.dart',
  'packages/domain/lib/src/ledger_state/mutators/ledger_state_transaction.dart',
];
const Map<String, ({List<String> exclude, List<String> include})>
_expectedScopes = {
  'MONEY-1': (include: _domainAndAnalysisCodeRoots, exclude: _none),
  'MONEY-2': (include: _allCodeRoots, exclude: _none),
  'MONEY-4': (include: _allCodeRoots, exclude: _formatSeam),
  'MONEY-8': (include: _allCodeRoots, exclude: _none),
  'MONEY-9': (include: _allCodeRoots, exclude: _none),
  'MONEY-12': (
    include: _allCodeRoots,
    exclude: ['app/lib/ui/format/money_format.dart'],
  ),
  'MONEY-13': (
    include: ['app/lib/persistence/', 'app/test/persistence/'],
    exclude: _none,
  ),
  'ENUM-4': (include: _allSourceRoots, exclude: _none),
  'DATE-1': (include: _allSourceRoots, exclude: _none),
  'DATE-2': (include: _allSourceRoots, exclude: _none),
  'DATE-3': (
    include: _allSourceRoots,
    exclude: [
      'app/lib/ui/shell/day_ticker.dart',
      'packages/test_support/lib/src/local_time.dart',
    ],
  ),
  'DATE-4': (include: _allSourceRoots, exclude: _none),
  'DATE-5': (include: _allSourceRoots, exclude: _none),
  'BOUND-2': (include: _domainAndAnalysisRoots, exclude: _none),
  'BOUND-3': (include: _layeredPackageRoots, exclude: _none),
  'BOUND-6': (include: _appLibRoots, exclude: _persistenceSeams),
  'BOUND-7': (include: _flutterRoots, exclude: _none),
  'BOUND-18': (include: _appLibRoots, exclude: _widgetSeams),
  'BOUND-22': (include: ['app/lib/boot/'], exclude: _none),
  'BOUND-26': (include: ['app/integration_test/flows/'], exclude: _none),
  'WIDG-2': (include: _uiRoots, exclude: _none),
  'WIDG-3': (include: _uiRoots, exclude: _none),
  'WIDG-6': (include: _uiRoots, exclude: _none),
  'LIFE-10': (include: _uiRoots, exclude: _none),
  'NAV-5': (include: _uiRoots, exclude: _sheetSeam),
  'NAV-6': (include: _uiRoots, exclude: _none),
  'RIVER-2': (include: _appLibRoots, exclude: _none),
  'RIVER-3': (include: _appLibRoots, exclude: _none),
  'RIVER-8': (include: _appLibRoots, exclude: _none),
  'SEC-2': (include: _allCodeRoots, exclude: _none),
  'SEC-3': (include: _allCodeRoots, exclude: _none),
  'SEC-4': (
    include: _allCodeRoots,
    exclude: ['app/test/support/xlsx_namespaces.dart'],
  ),
  'SEC-5': (include: _allLibRoots, exclude: ['app/lib/boot/app_config.dart']),
  'SEC-6': (include: ['app/lib/persistence/database/'], exclude: _none),
  'SEC-7': (include: _allLibRoots, exclude: _none),
  'SEC-8': (include: _allCodeRoots, exclude: _none),
  'SEC-10': (include: _allCodeRoots, exclude: _none),
  'STR-2': (include: _allLibRoots, exclude: _none),
  'BOUND-1': (include: _uiRoots, exclude: _none),
  'I18N-1': (include: _uiRoots, exclude: _none),
  'I18N-2': (include: _uiRoots, exclude: _none),
  'I18N-9': (include: _uiRoots, exclude: _none),
  'I18N-10': (include: _uiRoots, exclude: _themeSeam),
  'I18N-3': (include: _uiRoots, exclude: _none),
  'I18N-4': (include: _uiRoots, exclude: _formatSeam),
  'I18N-12': (include: _uiRoots, exclude: _themeSeam),
  'COMMENT-1': (include: _allDartRoots, exclude: _none),
  'DEPR-3': (include: _allDartRoots, exclude: _none),
  'SEAM-1': (include: _seamRoots, exclude: ['app/lib/boot/platform_info.dart']),
  'SEAM-2': (include: _seamRoots, exclude: ['app/lib/boot/app_timer.dart']),
  'SEAM-3': (include: _seamRoots, exclude: ['app/lib/boot/app_logger.dart']),
  'SEAM-4': (
    include: _seamRoots,
    exclude: ['app/lib/settings/display_preferences_store.dart'],
  ),
  'SEAM-5': (include: _seamRoots, exclude: _formatSeam),
  'SEAM-6': (
    include: _seamRoots,
    exclude: ['packages/domain/lib/src/ids.dart'],
  ),
  'SEAM-8': (include: _seamRoots, exclude: _none),
  'SEAM-9': (
    include: _seamRoots,
    exclude: ['app/lib/boot/compute_runner.dart'],
  ),
  'SEAM-10': (include: _seamRoots, exclude: ['app/lib/persistence/mappers/']),
  'SEAM-11': (include: _seamRootsWithoutOcr, exclude: _none),
  'DATA-1': (include: _appLibRoots, exclude: ['app/lib/persistence/database/']),
  'SEAM-13': (include: _seamRoots, exclude: _none),
  'ASYNC-5': (include: _seamRoots, exclude: _none),
  'ASYNC-6': (include: _seamRoots, exclude: _none),
  'ASYNC-7': (include: _allDartRoots, exclude: _none),
  'ERR-1': (include: _allDartRoots, exclude: _none),
  'ERR-9': (include: _allDartRoots, exclude: _none),
  'ERR-2': (include: _allDartRoots, exclude: _boundarySeams),
  'ERR-4': (include: _allDartRoots, exclude: _none),
  'ERR-8': (include: _allDartRoots, exclude: _none),
  'TYPE-6': (include: _seamRoots, exclude: _none),
  'TYPE-7': (include: _seamRoots, exclude: _none),
  'TYPE-10': (include: _seamRoots, exclude: _none),
  'TYPE-17': (include: ['app/lib/', 'packages/analysis/lib/'], exclude: _none),
  'TEST-1': (include: testRoots, exclude: _none),
  'TEST-2': (include: testRoots, exclude: _none),
  'TEST-3': (include: testRoots, exclude: _none),
  'TEST-4': (include: testRoots, exclude: _none),
  'TEST-5': (include: testRoots, exclude: _none),
  'TEST-6': (include: testRoots, exclude: _none),
  'TEST-7': (include: testRoots, exclude: _none),
  'TEST-8': (include: testRoots, exclude: _none),
  'TEST-9': (include: unitTestRoots, exclude: ioSeams),
  'TEST-10': (include: testRoots, exclude: _none),
  'TEST-11': (include: testRoots, exclude: _none),
  'TEST-12': (include: testRoots, exclude: _none),
  'TEST-13': (include: testRoots, exclude: _none),
  'TEST-14': (include: testRoots, exclude: _none),
  'TEST-15': (include: testRoots, exclude: _none),
  'TEST-16': (include: testRoots, exclude: _none),
};
List<String> _fixture(String id, String kind) =>
    File('$_fixtureDirectory/$id.$kind.txt').readAsLinesSync();

Future<Directory> _repoWithLegacyViolation() async {
  final repo = temporaryDirectory('conventions_cli');
  await git(repo, ['init', '-q', '-b', _mainBranch]);
  writeFile(repo, _legacyPath, _violatingLine);
  writeFile(repo, _editedPath, _cleanLine);
  await git(repo, ['add', '.']);
  await git(repo, ['commit', '-q', '-m', 'legacy']);
  return repo;
}

Future<Directory> _repoWithSnapshot() async {
  final repo = await _repoWithLegacyViolation();
  writeFile(repo, _snapshotPath, '{}\n');
  await git(repo, ['add', '.']);
  await git(repo, ['commit', '-q', '-m', 'snapshot']);
  return repo;
}

Future<void> _commitOnFeature(Directory repo, void Function() change) async {
  await git(repo, ['switch', '-q', '-c', 'feature']);
  change();
  await git(repo, ['add', '-A']);
  await git(repo, ['commit', '-q', '-m', 'change']);
}

Future<ProcessResult> _runPersistence(Directory repo, List<String> mode) =>
    runCli(_cli, repo, [...mode, '--group', _persistenceGroupKey]);

List<String> _nonEmpty(List<String> lines) => [
  for (final line in lines)
    if (line.trim().isNotEmpty) line,
];

void _defineIncludeRootTests(ConventionRule rule, List<String> violating) {
  for (final root in rule.include) {
    test('${rule.id} fires under $root', () {
      final found = violationsIn(rule, '${root}sample.dart', violating);
      expect(found, isNotEmpty);
    });
  }
}

void _defineExcludeTests(ConventionRule rule, List<String> violating) {
  for (final seam in rule.exclude) {
    final seamPath = seam.endsWith('/') ? '${seam}sample.dart' : seam;
    test('${rule.id} is silent in the seam $seam', () {
      expect(rule.include.any(seamPath.startsWith), isTrue);
      expect(violationsIn(rule, seamPath, violating), isEmpty);
    });

    test('${rule.id} excludes the seam $seam only from the start', () {
      final nested = '${rule.include.first}nested/$seamPath';
      expect(violationsIn(rule, nested, violating), isNotEmpty);
    });
  }
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  group('convention rules', () {
    for (final rule in conventionRules) {
      final violating = _fixture(rule.id, 'violating');
      final allowed = _fixture(rule.id, 'allowed');

      test('${rule.id} fires on its violating sample', () {
        final found = violationsIn(rule, rule.samplePath, violating);
        expect(found, isNotEmpty);
        expect(found.first.toString(), contains('[${rule.id}]'));
        expect(found.first.toString(), contains(rule.alternative));
      });

      test('${rule.id} fires on every line of its violating sample', () {
        if (rule.pattern == null) return;
        for (final line in _nonEmpty(violating)) {
          final found = rule.isViolation(line, path: rule.samplePath);
          expect(found, isTrue, reason: line);
        }
      });

      test('${rule.id} stays silent on its allowed sample', () {
        expect(violationsIn(rule, rule.samplePath, allowed), isEmpty);
      });

      test('${rule.id} stays silent on every allowed line', () {
        if (rule.pattern == null) return;
        for (final line in _nonEmpty(allowed)) {
          final found = rule.isViolation(line, path: rule.samplePath);
          expect(found, isFalse, reason: line);
        }
      });

      test('${rule.id} ignores files outside its scope', () {
        expect(violationsIn(rule, _outOfScopePath, violating), isEmpty);
      });

      test('${rule.id} ignores generated files', () {
        final generated = rule.samplePath.replaceFirst('.dart', '.g.dart');
        expect(violationsIn(rule, generated, violating), isEmpty);
      });

      test('${rule.id} ignores files that are not Dart', () {
        final text = rule.samplePath.replaceFirst('.dart', '.txt');
        expect(violationsIn(rule, text, violating), isEmpty);
      });

      test('${rule.id} samples under its first include root', () {
        expect(rule.samplePath, '${rule.include.first}sample.dart');
      });

      test('${rule.id} matches paths only from the start', () {
        final nested = 'vendor/${rule.include.first}sample.dart';
        expect(violationsIn(rule, nested, violating), isEmpty);
      });

      _defineIncludeRootTests(rule, violating);
      _defineExcludeTests(rule, violating);
    }

    group('SEAM-1 in the native database connection', () {
      final rule = conventionRules.firstWhere((rule) => rule.id == 'SEAM-1');

      test('allows dart:io there', () {
        final found = violationsIn(rule, _nativeConnectionSeam, [
          "import 'dart:io';",
        ]);
        expect(found, isEmpty);
      });

      for (final line in [
        'if (Platform.isIOS) return;',
        'final target = defaultTargetPlatform;',
        'if (kIsWeb) return;',
      ]) {
        test('still bans $line there', () {
          final found = violationsIn(rule, _nativeConnectionSeam, [line]);
          expect(found, hasLength(1));
        });
      }

      test('bans dart:io in a sibling file', () {
        final sibling = _nativeConnectionSeam.replaceFirst('_native', '_web');
        final found = violationsIn(rule, sibling, ["import 'dart:io';"]);
        expect(found, hasLength(1));
      });
    });

    group('DATE-5 in the boot clock file', () {
      final rule = conventionRules.firstWhere((rule) => rule.id == 'DATE-5');
      List<String> found(String line) => [
        for (final finding in violationsIn(rule, clockSeam, [line])) finding.id,
      ];

      test('allows reading the clock there', () {
        expect(found('final now = DateTime.now();'), isEmpty);
        expect(found('final now = DateTime.timestamp();'), isEmpty);
      });

      for (final unit in ['milli', 'micro']) {
        test('still bans ${unit}secondsSinceEpoch there', () {
          final line = 'final id = DateTime.now().${unit}secondsSinceEpoch;';
          expect(found(line), ['DATE-5']);
        });
      }
    });

    test('SEAM-9 bans a prefixed compute only under app/lib', () {
      final rule = conventionRules.firstWhere((rule) => rule.id == 'SEAM-9');
      const lines = ['return f.compute(analysisItems, state);'];
      const domain = 'packages/domain/lib/sample.dart';
      expect(violationsIn(rule, 'app/lib/sample.dart', lines), hasLength(1));
      expect(violationsIn(rule, domain, lines), isEmpty);
    });

    test('SEAM-11 does not apply to packages/ocr', () {
      final rule = conventionRules.firstWhere((rule) => rule.id == 'SEAM-11');
      final found = violationsIn(rule, 'packages/ocr/lib/sample.dart', [
        "const channel = MethodChannel('x');",
      ]);
      expect(found, isEmpty);
    });

    group('multi-line calls', () {
      ConventionRule byId(String id) =>
          conventionRules.firstWhere((rule) => rule.id == id);

      List<int> linesOf(String id, List<String> lines) => [
        for (final found in violationsIn(byId(id), byId(id).samplePath, lines))
          found.line,
      ];

      for (final id in ['DATE-3', 'SEC-5', 'SEC-7', 'SEC-8']) {
        test('$id reports every statement of its violating sample', () {
          final lines = _nonEmpty(_fixture(id, 'violating')).toList();
          final starts = lines.where(
            (line) => !line.startsWith(' ') && !line.startsWith(')'),
          );
          expect(linesOf(id, lines), hasLength(starts.length));
        });
      }

      test('SEC-7 reports the line where the call starts', () {
        final lines = [
          'final a = 1;',
          'logger.error(',
          "  'x',",
          '  e: token,',
          ');',
        ];
        expect(linesOf('SEC-7', lines), [2]);
      });

      test('SEC-7 ignores a secret name after the call closes', () {
        final lines = ["logger.error('x');", 'final token = read();'];
        expect(linesOf('SEC-7', lines), isEmpty);
      });

      test('SEC-7 reports each call that carries a secret name', () {
        final lines = ['logger.error(token);', 'logger.error(email);'];
        expect(linesOf('SEC-7', lines), [1, 2]);
      });

      test('SEC-5 reports the line where a wrapped assignment starts', () {
        final lines = [
          'final a = 1;',
          'const apiToken =',
          "    'abcdef123456';",
        ];
        expect(linesOf('SEC-5', lines), [2]);
      });

      test('SEC-5 ignores a wrapped assignment of a config value', () {
        final lines = ['const apiToken =', "    String.fromEnvironment('X');"];
        expect(linesOf('SEC-5', lines), isEmpty);
      });

      test('SEC-7 sees a secret name inside a nested call', () {
        final lines = ["logger.error('x', error: StateError(token));"];
        expect(linesOf('SEC-7', lines), [1]);
      });

      test('SEC-7 sees a secret name three calls deep', () {
        final lines = ["logger.error('x', error: a(b(c(token))));"];
        expect(linesOf('SEC-7', lines), [1]);
      });

      test('SEC-7 ignores a secret name after a nested call closes', () {
        final lines = ['logger.error(a(b));', 'final token = read();'];
        expect(linesOf('SEC-7', lines), isEmpty);
      });

      test('SEC-8 sees a plus inside a nested call', () {
        final lines = ['final u = Uri.parse(join(base + path));'];
        expect(linesOf('SEC-8', lines), [1]);
      });

      test('SEC-8 reports the line where the call starts', () {
        final lines = [
          'final a = 1;',
          'final u = Uri.parse(',
          '  base + path,',
          ');',
        ];
        expect(linesOf('SEC-8', lines), [2]);
      });

      test('SEC-8 ignores a plus after the call closes', () {
        final lines = [
          "final u = Uri.parse('https://a.b/');",
          'final n = a + b;',
        ];
        expect(linesOf('SEC-8', lines), isEmpty);
      });

      test('TYPE-6 reports each where call of its violating sample', () {
        expect(linesOf('TYPE-6', _fixture('TYPE-6', 'violating')), [
          1,
          2,
          3,
          9,
        ]);
      });

      test('STR-2 reports each RegExp of its violating sample', () {
        expect(linesOf('STR-2', _fixture('STR-2', 'violating')), [
          1,
          2,
          4,
          7,
          10,
          12,
          13,
          14,
        ]);
      });

      test('DATE-3 reports the line where a wrapped epoch call starts', () {
        final lines = [
          'final a = 1;',
          'final d = DateTime.fromMillisecondsSinceEpoch(',
          '  read(row(column)),',
          ');',
          'final e = DateTime.utc(2026, isUtc: true);',
        ];
        expect(linesOf('DATE-3', lines), [2]);
      });

      test('DATE-3 ignores isUtc that belongs to the next call', () {
        final lines = [
          'final a = DateTime.fromMicrosecondsSinceEpoch(value);',
          'final b = convert(value, isUtc: true);',
        ];
        expect(linesOf('DATE-3', lines), [1]);
      });

      test('SEC-7 follows a wrapped provider chain', () {
        final lines = [
          'ref',
          '    .read(appLoggerProvider)',
          "    .error('x', error: token);",
        ];
        expect(linesOf('SEC-7', lines), [2]);
      });

      test('TYPE-6 reports the wrapped orElse of firstWhere', () {
        final lines = [
          'final kind = kinds.firstWhere(',
          '  (kind) => matches(kind),',
          '  orElse: () => fallback,',
          ');',
        ];
        expect(linesOf('TYPE-6', lines), [3]);
      });

      test('SEC-8 sees a plus after a nested call', () {
        final lines = ['final u = Uri.parse(', '  host(a) + path,', ');'];
        expect(linesOf('SEC-8', lines), [1]);
      });
    });

    test('every listed package is covered by the lib and test roots', () {
      final packages = [
        for (final line in File('packages.txt').readAsLinesSync())
          if (line.isNotEmpty && !line.startsWith('#')) line,
      ];
      final covered = packages.where(
        (name) => !_packagesWithoutLibRoot.contains(name),
      );
      expect(packages, containsAll(_packagesWithoutLibRoot));
      expect(allLibRoots, containsAll(covered.map((name) => '$name/lib/')));
      expect(testRoots, containsAll(covered.map((name) => '$name/test/')));
    });

    test('integration tests are checked as tests', () {
      const root = 'app/integration_test/';
      expect(allDartRoots, contains(root));
      expect(testRoots, contains(root));
      expect(unitTestRoots, isNot(contains(root)));
    });

    test('every rule has its documented scope', () {
      final ids = conventionRules.map((rule) => rule.id);
      expect(ids.toSet(), _expectedScopes.keys.toSet());
      for (final rule in conventionRules) {
        final expected = _expectedScopes[rule.id]!;
        expect(rule.include, expected.include, reason: rule.id);
        expect(rule.exclude, expected.exclude, reason: rule.id);
      }
    });

    test('rule ids are unique', () {
      final ids = conventionRules.map((rule) => rule.id);
      expect(ids.toSet(), hasLength(conventionRules.length));
    });

    test('every allowed line is exercised by its allowed fixture', () {
      for (final rule in conventionRules) {
        final text = _fixture(rule.id, 'allowed').join('\n');
        for (final line in rule.allowedLines) {
          expect(text, contains(line), reason: rule.id);
        }
      }
    });
  });

  test('the analyze script points to the tracker', () {
    final script = File(_analyzeScript).readAsStringSync();

    expect(script, contains(_trackerPath));
  });

  group('conventions CLI', () {
    late Directory repo;

    setUp(() async => repo = await _repoWithLegacyViolation());

    test('--base reports an edited violating file, not a legacy one', () async {
      await git(repo, ['switch', '-q', '-c', 'feature']);
      writeFile(repo, _editedPath, _violatingLine);
      await git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await runCli(_cli, repo, ['--base', _mainBranch]);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_editedPath:1: [ASYNC-7]'));
      expect(result.stderr, contains('use async and await'));
      expect(result.stderr, contains(_trackerPath));
      expect(result.stderr, isNot(contains(_legacyPath)));
    });

    test(
      '--staged reports a staged violating file, not a legacy one',
      () async {
        writeFile(repo, _editedPath, _violatingLine);
        await git(repo, ['add', _editedPath]);
        final result = await runCli(_cli, repo, ['--staged']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains(_editedPath));
        expect(result.stderr, isNot(contains(_legacyPath)));
      },
    );

    test('--base passes when the edited files are clean', () async {
      await git(repo, ['switch', '-q', '-c', 'feature']);
      writeFile(repo, _editedPath, '${_cleanLine}final other = 1;\n');
      await git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await runCli(_cli, repo, ['--base', _mainBranch]);
      expect(result.exitCode, 0);
      expect(result.stdout, isNot(contains(_trackerPath)));
      expect(result.stderr, isNot(contains(_trackerPath)));
    });

    test('--all reports the legacy file too', () async {
      final result = await runCli(_cli, repo, ['--all']);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_legacyPath:1: [ASYNC-7]'));
    });

    test('--group runs only that group', () async {
      final runs = await Future.wait([
        runCli(_cli, repo, ['--all', '--group', 'boundaries']),
        runCli(_cli, repo, ['--all', '--group', 'async']),
      ]);
      final ui = runs[0];
      final source = runs[1];
      expect(ui.exitCode, 0);
      expect(source.exitCode, 1);
    });

    test('an unknown group fails', () async {
      final result = await runCli(_cli, repo, ['--all', '--group', 'nope']);
      expect(result.exitCode, 2);
    });

    test('a git failure names the command and exits with 2', () async {
      final result = await runCli(_cli, repo, ['--base', 'no-such-branch']);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('git diff'));
    });

    test('no arguments print usage', () async {
      final result = await runCli(_cli, repo, []);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('usage'));
    });

    test('explicit files are checked', () async {
      final result = await runCli(_cli, repo, [_legacyPath]);
      expect(result.exitCode, 1);
    });
  });
  group('released drift schema snapshots', () {
    late Directory repo;

    setUp(() async => repo = await _repoWithSnapshot());

    test(
      '--base fails when a snapshot already on the base is edited',
      () async {
        await _commitOnFeature(
          repo,
          () => writeFile(repo, _snapshotPath, '{"edited": true}\n'),
        );
        final result = await _runPersistence(repo, ['--base', _mainBranch]);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath:1: [DATA-6]'));
        expect(result.stderr, contains(_migrationAlternative));
      },
    );

    test(
      '--base fails when a snapshot already on the base is deleted',
      () async {
        await _commitOnFeature(
          repo,
          () => File('${repo.path}/$_snapshotPath').deleteSync(),
        );
        final result = await _runPersistence(repo, ['--base', _mainBranch]);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath:1: [DATA-6]'));
      },
    );

    test('--base passes when a new snapshot is added', () async {
      await _commitOnFeature(
        repo,
        () => writeFile(repo, _nextSnapshotPath, '{}\n'),
      );
      final result = await _runPersistence(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 0);
    });

    test(
      '--staged fails when a snapshot already committed is edited',
      () async {
        writeFile(repo, _snapshotPath, '{"edited": true}\n');
        await git(repo, ['add', _snapshotPath]);
        final result = await _runPersistence(repo, ['--staged']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath:1: [DATA-6]'));
      },
    );

    test('--staged passes when only a new snapshot is staged', () async {
      writeFile(repo, _nextSnapshotPath, '{}\n');
      await git(repo, ['add', _nextSnapshotPath]);
      final result = await _runPersistence(repo, ['--staged']);
      expect(result.exitCode, 0);
    });

    test(
      '--all fails against origin/main when a snapshot was edited',
      () async {
        await git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);
        await _commitOnFeature(
          repo,
          () => writeFile(repo, _snapshotPath, '{"edited": true}\n'),
        );
        final result = await _runPersistence(repo, ['--all']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath:1: [DATA-6]'));
      },
    );

    test('--all ignores snapshots that main added after the branch', () async {
      await git(repo, ['switch', '-q', '-c', 'feature']);
      await git(repo, ['switch', '-q', _mainBranch]);
      writeFile(repo, _nextSnapshotPath, '{}\n');
      await git(repo, ['add', '-A']);
      await git(repo, ['commit', '-q', '-m', 'next']);
      await git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);
      await git(repo, ['switch', '-q', 'feature']);
      final result = await _runPersistence(repo, ['--all']);
      expect(result.exitCode, 0);
    });

    test('--all passes when origin/main does not exist', () async {
      writeFile(repo, _snapshotPath, '{"edited": true}\n');
      final result = await _runPersistence(repo, ['--all']);
      expect(result.exitCode, 0);
    });

    test('explicit files run no immutability check', () async {
      writeFile(repo, _snapshotPath, '{"edited": true}\n');
      final result = await runCli(_cli, repo, [_snapshotPath]);
      expect(result.exitCode, 0);
    });
  });
}

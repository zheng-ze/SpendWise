import 'dart:io';

import 'package:test/test.dart';

import '../convention_rules.dart';
import '../test_rules.dart';

import 'support/compiled_cli.dart';

final String _cli = compileConventions();

const _fixtureDirectory = 'convention_fixtures';
const _outOfScopePath = 'docs/sample.dart';
const _legacyPath = 'app/lib/legacy.dart';
const _editedPath = 'app/lib/edited.dart';
const _thenCall = 'then';
const _violatingLine = 'load().$_thenCall((value) => use(value));\n';
const _cleanLine = 'final value = await load();\n';
const _mainBranch = 'main';
const _snapshotPath = 'app/drift_schemas/drift_schema_v1.json';
const _nextSnapshotPath = 'app/drift_schemas/drift_schema_v2.json';
const _persistenceGroupKey = 'persistence';
const _migrationAlternative = 'add a new migration step';
const _libRoots = ['app/lib/', 'packages/domain/lib/', 'packages/ocr/lib/'];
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
const _stringsSeam = ['app/lib/ui/strings/'];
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
  'DATE-5': (
    include: _allSourceRoots,
    exclude: ['app/lib/boot/providers.dart'],
  ),
  'DATE-8': (include: _allSourceRoots, exclude: _none),
  'BOUND-2': (include: _domainAndAnalysisRoots, exclude: _none),
  'BOUND-3': (include: _layeredPackageRoots, exclude: _none),
  'BOUND-6': (include: _appLibRoots, exclude: _persistenceSeams),
  'BOUND-7': (include: _flutterRoots, exclude: _none),
  'BOUND-18': (include: _appLibRoots, exclude: _widgetSeams),
  'WIDG-2': (include: _uiRoots, exclude: _none),
  'WIDG-3': (include: _uiRoots, exclude: _none),
  'WIDG-6': (include: _uiRoots, exclude: _none),
  'LIFE-10': (include: _uiRoots, exclude: _none),
  'NAV-5': (include: _uiRoots, exclude: _sheetSeam),
  'NAV-6': (include: _uiRoots, exclude: _none),
  'RIVER-2': (include: _appLibRoots, exclude: _none),
  'RIVER-3': (include: _appLibRoots, exclude: _none),
  'RIVER-8': (include: _appLibRoots, exclude: _none),
  'lint-suppression': (include: _libRoots, exclude: _none),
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
  'I18N-3': (include: _uiRoots, exclude: _stringsSeam),
  'I18N-4': (include: _uiRoots, exclude: _formatSeam),
  'I18N-12': (include: _uiRoots, exclude: _themeSeam),
  'COMMENT-1': (include: _allDartRoots, exclude: _none),
  'DEPR-3': (include: _allDartRoots, exclude: _none),
  'DEPR-4': (include: _appLibRoots, exclude: _none),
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
const Map<String, String> _expectedGroups = {
  'MONEY-1': 'money',
  'MONEY-2': 'money',
  'MONEY-4': 'money',
  'MONEY-8': 'money',
  'MONEY-9': 'money',
  'MONEY-12': 'money',
  'MONEY-13': 'money',
  'ENUM-4': 'enums',
  'DATE-1': 'dates',
  'DATE-2': 'dates',
  'DATE-3': 'dates',
  'DATE-4': 'dates',
  'DATE-5': 'dates',
  'DATE-8': 'dates',
  'BOUND-2': 'boundaries',
  'BOUND-3': 'boundaries',
  'BOUND-6': 'boundaries',
  'BOUND-7': 'boundaries',
  'BOUND-18': 'boundaries',
  'WIDG-2': 'widgets',
  'WIDG-3': 'widgets',
  'WIDG-6': 'widgets',
  'LIFE-10': 'lifecycle',
  'NAV-5': 'navigation',
  'NAV-6': 'navigation',
  'RIVER-2': 'riverpod',
  'RIVER-3': 'riverpod',
  'RIVER-8': 'riverpod',
  'lint-suppression': 'source',
  'SEC-2': 'security',
  'SEC-3': 'security',
  'SEC-4': 'security',
  'SEC-5': 'security',
  'SEC-6': 'security',
  'SEC-7': 'security',
  'SEC-8': 'security',
  'SEC-10': 'security',
  'STR-2': 'strings',
  'BOUND-1': 'boundaries',
  'I18N-1': 'i18n-a11y',
  'I18N-2': 'i18n-a11y',
  'I18N-9': 'i18n-a11y',
  'I18N-10': 'i18n-a11y',
  'I18N-3': 'i18n-a11y',
  'I18N-4': 'i18n-a11y',
  'I18N-12': 'i18n-a11y',
  'COMMENT-1': 'source',
  'DEPR-3': 'deprecated',
  'DEPR-4': 'deprecated',
  'SEAM-1': 'seams',
  'SEAM-2': 'seams',
  'SEAM-3': 'seams',
  'SEAM-4': 'seams',
  'SEAM-5': 'seams',
  'SEAM-6': 'seams',
  'SEAM-8': 'seams',
  'SEAM-9': 'seams',
  'SEAM-10': 'seams',
  'SEAM-11': 'seams',
  'DATA-1': 'persistence',
  'SEAM-13': 'seams',
  'ASYNC-5': 'async',
  'ASYNC-6': 'async',
  'ASYNC-7': 'async',
  'ERR-1': 'errors',
  'ERR-9': 'errors',
  'ERR-2': 'errors',
  'ERR-4': 'errors',
  'ERR-8': 'errors',
  'TYPE-6': 'types',
  'TYPE-7': 'types',
  'TYPE-10': 'types',
  'TYPE-17': 'types',
  'TEST-1': testsGroup,
  'TEST-2': testsGroup,
  'TEST-3': testsGroup,
  'TEST-4': testsGroup,
  'TEST-5': testsGroup,
  'TEST-6': testsGroup,
  'TEST-7': testsGroup,
  'TEST-8': testsGroup,
  'TEST-9': testsGroup,
  'TEST-10': testsGroup,
  'TEST-11': testsGroup,
  'TEST-12': testsGroup,
  'TEST-13': testsGroup,
  'TEST-14': testsGroup,
  'TEST-15': testsGroup,
  'TEST-16': testsGroup,
};

List<String> _fixture(String id, String kind) =>
    File('$_fixtureDirectory/$id.$kind.txt').readAsLinesSync();

Future<ProcessResult> _git(Directory repo, List<String> arguments) =>
    Process.run('git', arguments, workingDirectory: repo.path);

void _write(Directory repo, String path, String content) {
  final file = File('${repo.path}/$path');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

Future<Directory> _repoWithLegacyViolation() async {
  final repo = Directory.systemTemp.createTempSync('conventions_cli');
  await _git(repo, ['init', '-q', '-b', _mainBranch]);
  await _git(repo, ['config', 'user.email', 'test@example.com']);
  await _git(repo, ['config', 'user.name', 'Test']);
  await _git(repo, ['config', 'commit.gpgsign', 'false']);
  await _git(repo, [
    'config',
    'core.hooksPath',
    if (Platform.isWindows) 'NUL' else '/dev/null',
  ]);
  _write(repo, _legacyPath, _violatingLine);
  _write(repo, _editedPath, _cleanLine);
  await _git(repo, ['add', '.']);
  await _git(repo, ['commit', '-q', '-m', 'legacy']);
  return repo;
}

Future<Directory> _repoWithSnapshot() async {
  final repo = await _repoWithLegacyViolation();
  _write(repo, _snapshotPath, '{}\n');
  await _git(repo, ['add', '.']);
  await _git(repo, ['commit', '-q', '-m', 'snapshot']);
  return repo;
}

Future<void> _commitOnFeature(Directory repo, void Function() change) async {
  await _git(repo, ['switch', '-q', '-c', 'feature']);
  change();
  await _git(repo, ['add', '-A']);
  await _git(repo, ['commit', '-q', '-m', 'change']);
}

Future<ProcessResult> _runPersistence(Directory repo, List<String> mode) =>
    _runCli(repo, [...mode, '--group', _persistenceGroupKey]);

Future<ProcessResult> _runCli(Directory repo, List<String> arguments) {
  return Process.run('dart', [_cli, ...arguments], workingDirectory: repo.path);
}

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
          expect(rule.isViolation(line), isTrue, reason: line);
        }
      });

      test('${rule.id} stays silent on its allowed sample', () {
        expect(violationsIn(rule, rule.samplePath, allowed), isEmpty);
      });

      test('${rule.id} stays silent on every allowed line', () {
        if (rule.pattern == null) return;
        for (final line in _nonEmpty(allowed)) {
          expect(rule.isViolation(line), isFalse, reason: line);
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
          found.lineNumber,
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
          if (line.isNotEmpty && !line.startsWith('#')) line.split(' ').first,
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

    test('every rule has its documented group', () {
      final groups = {for (final rule in conventionRules) rule.id: rule.group};
      expect(groups, _expectedGroups);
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

  group('conventions CLI', () {
    late Directory repo;

    setUp(() async => repo = await _repoWithLegacyViolation());
    tearDown(() => repo.deleteSync(recursive: true));

    test('--base reports an edited violating file, not a legacy one', () async {
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      _write(repo, _editedPath, _violatingLine);
      await _git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await _runCli(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_editedPath:1: [ASYNC-7]'));
      expect(result.stderr, contains('use async and await'));
      expect(result.stderr, isNot(contains(_legacyPath)));
    });

    test(
      '--staged reports a staged violating file, not a legacy one',
      () async {
        _write(repo, _editedPath, _violatingLine);
        await _git(repo, ['add', _editedPath]);
        final result = await _runCli(repo, ['--staged']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains(_editedPath));
        expect(result.stderr, isNot(contains(_legacyPath)));
      },
    );

    test('--base passes when the edited files are clean', () async {
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      _write(repo, _editedPath, '${_cleanLine}final other = 1;\n');
      await _git(repo, ['commit', '-q', '-am', 'edit']);
      final result = await _runCli(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 0);
    });

    test('--all reports the legacy file too', () async {
      final result = await _runCli(repo, ['--all']);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('$_legacyPath:1: [ASYNC-7]'));
    });

    test('--group runs only that group', () async {
      final runs = await Future.wait([
        _runCli(repo, ['--all', '--group', 'boundaries']),
        _runCli(repo, ['--all', '--group', 'async']),
      ]);
      final ui = runs[0];
      final source = runs[1];
      expect(ui.exitCode, 0);
      expect(source.exitCode, 1);
    });

    test('an unknown group fails', () async {
      final result = await _runCli(repo, ['--all', '--group', 'nope']);
      expect(result.exitCode, 2);
    });

    test('a git failure names the command and exits with 2', () async {
      final result = await _runCli(repo, ['--base', 'no-such-branch']);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('git diff'));
    });

    test('no arguments print usage', () async {
      final result = await _runCli(repo, []);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('usage'));
    });

    test('explicit files are checked', () async {
      final result = await _runCli(repo, [_legacyPath]);
      expect(result.exitCode, 1);
    });
  });
  group('released drift schema snapshots', () {
    late Directory repo;

    setUp(() async => repo = await _repoWithSnapshot());
    tearDown(() => repo.deleteSync(recursive: true));

    test(
      '--base fails when a snapshot already on the base is edited',
      () async {
        await _commitOnFeature(
          repo,
          () => _write(repo, _snapshotPath, '{"edited": true}\n'),
        );
        final result = await _runPersistence(repo, ['--base', _mainBranch]);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath: [DATA-6]'));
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
        expect(result.stderr, contains('$_snapshotPath: [DATA-6]'));
      },
    );

    test('--base passes when a new snapshot is added', () async {
      await _commitOnFeature(
        repo,
        () => _write(repo, _nextSnapshotPath, '{}\n'),
      );
      final result = await _runPersistence(repo, ['--base', _mainBranch]);
      expect(result.exitCode, 0);
    });

    test(
      '--staged fails when a snapshot already committed is edited',
      () async {
        _write(repo, _snapshotPath, '{"edited": true}\n');
        await _git(repo, ['add', _snapshotPath]);
        final result = await _runPersistence(repo, ['--staged']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath: [DATA-6]'));
      },
    );

    test('--staged passes when only a new snapshot is staged', () async {
      _write(repo, _nextSnapshotPath, '{}\n');
      await _git(repo, ['add', _nextSnapshotPath]);
      final result = await _runPersistence(repo, ['--staged']);
      expect(result.exitCode, 0);
    });

    test(
      '--all fails against origin/main when a snapshot was edited',
      () async {
        await _git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);
        await _commitOnFeature(
          repo,
          () => _write(repo, _snapshotPath, '{"edited": true}\n'),
        );
        final result = await _runPersistence(repo, ['--all']);
        expect(result.exitCode, 1);
        expect(result.stderr, contains('$_snapshotPath: [DATA-6]'));
      },
    );

    test('--all ignores snapshots that main added after the branch', () async {
      await _git(repo, ['switch', '-q', '-c', 'feature']);
      await _git(repo, ['switch', '-q', _mainBranch]);
      _write(repo, _nextSnapshotPath, '{}\n');
      await _git(repo, ['add', '-A']);
      await _git(repo, ['commit', '-q', '-m', 'next']);
      await _git(repo, ['update-ref', 'refs/remotes/origin/main', 'HEAD']);
      await _git(repo, ['switch', '-q', 'feature']);
      final result = await _runPersistence(repo, ['--all']);
      expect(result.exitCode, 0);
    });

    test('--all passes when origin/main does not exist', () async {
      _write(repo, _snapshotPath, '{"edited": true}\n');
      final result = await _runPersistence(repo, ['--all']);
      expect(result.exitCode, 0);
    });

    test('explicit files run no immutability check', () async {
      _write(repo, _snapshotPath, '{"edited": true}\n');
      final result = await _runCli(repo, [_snapshotPath]);
      expect(result.exitCode, 0);
    });
  });
}

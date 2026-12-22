import 'convention_rules.dart';
import 'test_assertion_lines.dart';
import 'test_hygiene_lines.dart';
import 'test_state_lines.dart';

const testsGroup = 'tests';
const List<String> testRoots = [...allTestRoots, 'tool/test/'];
const ioSeams = [
  'app/test/conventions/repo_conventions_test.dart',
  'app/test/platform/orientation_config_test.dart',
  'app/test/persistence/schema_snapshot_test.dart',
  'app/test/persistence/database_connection_native_test.dart',
  'app/test/import/import_file_picker_service_test.dart',
  'app/test/ui/transactions/receipt_scan/receipt_scan_flow_test.dart',
  'packages/ocr/test/fixtures_corpus_test.dart',
];

ConventionRule _testRule(
  String id,
  String banned,
  String alternative,
  List<int> Function(List<String>) finder, {
  List<String> include = testRoots,
  List<String> exclude = const [],
}) => ConventionRule(
  id: id,
  group: testsGroup,
  banned: banned,
  alternative: alternative,
  lineFinder: finder,
  include: include,
  exclude: exclude,
);

final testConventionRules = <ConventionRule>[
  _testRule(
    'TEST-1',
    'skip, solo, retry, fail() and markTestSkipped in tests',
    'delete or fix the test',
    suppressedTestLines,
  ),
  _testRule(
    'TEST-2',
    'a test whose only assertions are isNotNull or anything',
    'assert the value',
    weakAssertionLines,
  ),
  _testRule(
    'TEST-3',
    'throwsException and throwsA on anything, Object, Exception or Error',
    'use a specific exception type',
    broadExceptionLines,
  ),
  _testRule(
    'TEST-4',
    'Future.delayed, sleep and pump with an inline Duration in tests',
    'use pumpAndSettle, pumpEventQueue or a fake timer',
    realWaitLines,
  ),
  _testRule(
    'TEST-5',
    'unseeded Random in tests',
    'use a seeded Random and an injected clock',
    unseededRandomLines,
  ),
  _testRule(
    'TEST-6',
    'print and ignore comments in tests',
    'remove them',
    noisyTestLines,
  ),
  _testRule(
    'TEST-7',
    'testWidgets without a named-constant timeout',
    'set a timeout',
    untimedWidgetTestLines,
  ),
  _testRule(
    'TEST-8',
    'mutable state shared across tests',
    'build state per test',
    sharedStateLines,
  ),
  _testRule(
    'TEST-9',
    'real network or disk access in unit tests',
    'use an in-memory fake',
    externalIoLines,
    include: unitTestRoots,
    exclude: ioSeams,
  ),
  _testRule(
    'TEST-10',
    'mockito and golden assertions',
    'use hand-written fakes; no goldens during the UI revamp',
    mockAndGoldenLines,
  ),
  _testRule(
    'TEST-11',
    'a test with no assertion',
    'assert the observable result',
    missingAssertionLines,
  ),
  _testRule(
    'TEST-12',
    'an assertion that cannot fail',
    'assert a value the code under test produces',
    tautologyLines,
  ),
  _testRule(
    'TEST-13',
    'expect inside if or catch in a test',
    'assert the condition first or use throwsA',
    conditionalAssertionLines,
  ),
  _testRule(
    'TEST-14',
    'an async matcher whose result is dropped',
    'use await expectLater',
    unawaitedMatcherLines,
  ),
  _testRule(
    'TEST-15',
    'Stopwatch in tests',
    'use a fake clock',
    stopwatchLines,
  ),
  _testRule(
    'TEST-16',
    'a global test override that is never reset',
    'reset it with addTearDown or tearDown',
    leakedOverrideLines,
  ),
];

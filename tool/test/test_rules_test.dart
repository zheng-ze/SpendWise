import 'package:test/test.dart';

import '../convention_rules.dart';
import '../test_rules.dart';

String _inMain(String body) => 'void main() {\n  $body\n}';

String _inTest(String body) =>
    "void main() {\n  test('a', () {\n$body\n  });\n}";

String _timed(String timeout) =>
    _inMain("testWidgets('a', body, timeout: $timeout);");

final _firing = <String, List<String>>{
  'TEST-1': [
    _inMain("test('a', body, skip: true);"),
    _inMain("test('a', body, solo: true);"),
    _inMain("group('a', body, retry: 2);"),
    _inMain("testWidgets('a', body, skip: true);"),
    "@Skip('later')\nlibrary;",
    '@Retry(2)\nlibrary;',
    "void f() => fail('no');",
    "void f() => markTestSkipped('no');",
  ],
  'TEST-2': [
    _inTest('expect(a, isNotNull);'),
    _inTest('expect(a, anything);'),
    _inTest('expect(a, isNot(null));'),
    _inTest('expect(a, isNot(isNull));'),
  ],
  'TEST-3': [
    'final matcher = throwsException;',
    'final matcher = throwsA(anything);',
    'final matcher = throwsA(isA<Object>());',
    'final matcher = throwsA(isA<Exception>());',
    "final matcher = throwsA(isA<Error>().having(read, 'a', 1));",
  ],
  'TEST-4': [
    'void f() => sleep(wait);',
    'void f() => Future.delayed(wait);',
    'void f() => tester.pump(const Duration(seconds: 1));',
    'void f() => tester.pump(Duration(seconds: 1));',
  ],
  'TEST-5': ['final random = Random();'],
  'TEST-6': [
    "void f() => print('a');",
    "void f() => debugPrint('a');",
    '// ignore_for_file: avoid_print',
  ],
  'TEST-7': [
    _inMain("testWidgets('a', body);"),
    _timed('const Timeout(Duration(seconds: 1))'),
    _timed('wrap(limit)'),
    _timed('5'),
  ],
  'TEST-8': [
    'var counter = 0;',
    'void main() {\n  late final Ledger ledger;\n}',
    "void main() {\n  group('a', () {\n    var counter = 0;\n  });\n}",
  ],
  'TEST-9': [
    "import 'package:http/http.dart';",
    "import 'package:dio/dio.dart';",
    "final file = File('a');",
    "final directory = Directory('a');",
    'final client = HttpClient();',
    'final image = Image.network(url);',
    'final image = NetworkImage(url);',
    'final socket = Socket.connect(host, port);',
  ],
  'TEST-10': [
    "import 'package:mockito/mockito.dart';",
    "final matcher = matchesGoldenFile('a.png');",
    'final comparator = goldenFileComparator;',
  ],
  'TEST-11': [
    _inTest('run();'),
    _inMain("testWidgets('a', (tester) async {});"),
  ],
  'TEST-12': [
    'void f() => expect(true, isTrue);',
    'void f() => expect(false, isFalse);',
    'void f() => expect(null, isNull);',
    'void f() => expect(a.b, a.b);',
  ],
  'TEST-13': [
    _inTest('if (ready) expect(a, 1);'),
    _inTest('try {} on StateError catch (error) { expect(error, 1); }'),
    _inTest('final list = [if (ready) expect(a, 1)];'),
  ],
  'TEST-14': [
    'void f() {\n  expectLater(a, emits(1));\n}',
    'void f() => expect(future, completes);',
    'void f() => expect(future, completion(1));',
    'void f() => expect(stream, emitsInOrder([1]));',
    'void f() => expect(() async => run(), throwsStateError);',
    'void f() => expect(() async => run(), throwsA(isA<StateError>()));',
  ],
  'TEST-15': ['final timer = Stopwatch();'],
  'TEST-16': [
    'void f() => debugDefaultTargetPlatformOverride = ios;',
    'void f() => tester.view.physicalSize = size;',
    'void f() => tester.platformDispatcher.textScaleFactorTestValue = 2;',
    'void f() => tester.binding.setSurfaceSize(size);',
    'void f() => messenger.setMockMethodCallHandler(channel, handler);',
    '''
void f() {
  addTearDown(() => messenger.setMockMethodCallHandler(other, null));
  messenger.setMockMethodCallHandler(channel, handler);
}''',
  ],
};

final _silent = <String, List<String>>{
  'TEST-1': ['void f() => probe.fail();', _inMain('run(skip: true);')],
  'TEST-2': [
    _inTest('expect(a, isNotNull);\nexpect(a, 1);'),
    _inTest('run();'),
  ],
  'TEST-3': [
    'final matcher = isA<Exception>();',
    'final matcher = throwsA(isA<StateError>());',
  ],
  'TEST-4': ['void f() => tester.pump(routeTransition);'],
  'TEST-5': ['final random = Random(1);'],
  'TEST-7': [
    _timed('uiTestTimeout'),
    _timed('support.uiTestTimeout'),
    _timed('const Timeout(limit)'),
    _timed('Config.timeouts.ui'),
  ],
  'TEST-8': [
    '''
void main() {
  late Ledger ledger;
  void build() => ledger = Ledger();
  setUp(() => build());
}''',
    'const limit = 1;\nfinal other = 2;',
    'var counter = 0;\nvoid main() {\n  setUp(() => counter = 0);\n}',
  ],
  'TEST-11': [
    _inTest('assertNoDiagnostics(source);'),
    _inTest('verifyState(a);'),
  ],
  'TEST-12': ['void f() => expect(build(), build());'],
  'TEST-13': [
    _inTest('if (ready) run();\nexpect(a, 1);'),
    _inTest('if (ready) verify(a);\nexpect(a, 1);'),
  ],
  'TEST-14': [
    'Future<void> f() async {\n  await expectLater(a, emits(1));\n}',
    'void f() => expect(() => run(), throwsStateError);',
  ],
  'TEST-16': [
    '''
void f() {
  addTearDown(tester.view.reset);
  tester.view.physicalSize = size;
}''',
    '''
void f() {
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  messenger.setMockMethodCallHandler(channel, handler);
}''',
    '''
void f() {
  tearDown(() => tester.binding.setSurfaceSize(null));
  tester.binding.setSurfaceSize(size);
}''',
  ],
};

List<Violation> _findings(String id, String source) {
  final rule = testConventionRules.firstWhere((rule) => rule.id == id);
  return violationsIn(rule, rule.samplePath, source.split('\n'));
}

void _expectFiring(String id, List<String> sources) {
  for (final source in sources) {
    expect(_findings(id, source), isNotEmpty, reason: '$id: $source');
  }
}

void _expectSilent(String id, List<String> sources) {
  for (final source in sources) {
    expect(_findings(id, source), isEmpty, reason: '$id: $source');
  }
}

void main() {
  for (final entry in _firing.entries) {
    test(
      '${entry.key} reports each banned form',
      () => _expectFiring(entry.key, entry.value),
    );
  }

  for (final entry in _silent.entries) {
    test(
      '${entry.key} allows each legal form',
      () => _expectSilent(entry.key, entry.value),
    );
  }

  test('a finding names the line of the banned call', () {
    final found = _findings('TEST-15', '\n\nfinal timer = Stopwatch();');

    expect(found.single.lineNumber, 3);
  });
}

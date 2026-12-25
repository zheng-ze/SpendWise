import 'package:test/test.dart';

import '../coverage_exclusions.dart';

const _declarationOnly = <String, String>{
  'enum with constructor':
      "enum A { a('x'); const A(this.code); final String code; }",
  'typedef': 'typedef Handler = void Function(int value);',
  'abstract contract': 'abstract class Store { Future<void> save(int id); }',
  'const constructor with default':
      'class P { const P({this.size = 3}); final int size; }',
  'comment mentioning code': '// int get next { return 1; }\nclass A {}',
};

const _constantsOnly = <String, String>{
  'top-level constants': "const _gap = 4.0;\nconst _label = 'x';",
  'static const members':
      'abstract final class A {\n  static const gap = 4.0;\n'
      "  static const List<String> names = ['a;', 'b'];\n}",
  'static const members on one line': 'class A { static const gap = 4.0; }',
};
const _executable = <String, String>{
  'getter with block body':
      'class Counter { int value = 0; int get next { return ++value; } }',
  'method with block body': 'class A { void run() { print(1); } }',
  'arrow function': 'int twice(int x) => x * 2;',
  'field initializer': 'class A { final int size = 3; }',
  'top-level variable': 'var counter = 0;',
  'static field': 'class A { static const a = 1; static var b = 2; }',
  'setter': 'class A { int _v = 0; set v(int x) { _v = x; } }',
};

void main() {
  group('hasExecutableCode', () {
    for (final entry in _declarationOnly.entries) {
      test('${entry.key} has none', () {
        expect(hasExecutableCode(entry.value), isFalse);
      });
    }
    for (final entry in _constantsOnly.entries) {
      test('${entry.key} have none', () {
        expect(hasExecutableCode(entry.value), isFalse);
      });
    }
    for (final entry in _executable.entries) {
      test('${entry.key} is executable', () {
        expect(hasExecutableCode(entry.value), isTrue);
      });
    }
  });

  group('isCoverageExcluded', () {
    test('excludes the drift table declarations and named UI declarations', () {
      expect(
        isCoverageExcluded('lib/persistence/database/tables.dart'),
        isTrue,
      );
      expect(
        isCoverageExcluded('lib/ui/common/lists/column_text.dart'),
        isTrue,
      );
      expect(isCoverageExcluded('lib/ui/other/column_text.dart'), isFalse);
    });

    test('excludes the app entry point', () {
      expect(isCoverageExcluded('lib/main.dart'), isTrue);
    });

    test('excludes a UI form but not a form outside lib/ui', () {
      expect(
        isCoverageExcluded('lib/ui/accounts/source_edit_form.dart'),
        isTrue,
      );
      expect(isCoverageExcluded('lib/ledger/import_form.dart'), isFalse);
    });

    test('keeps other root-level sources', () {
      expect(isCoverageExcluded('lib/other/main.dart'), isFalse);
    });
  });
}

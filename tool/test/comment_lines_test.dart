import 'package:test/test.dart';

import '../comment_lines.dart';

List<int> _find(String source) => commentLineNumbers(source.split('\n'));

void main() {
  group('commentLineNumbers', () {
    test('finds a line comment and a doc comment', () {
      expect(_find('a;\n// one\n/// two\nb;'), [2, 3]);
    });

    test('finds a trailing comment', () {
      expect(_find('final a = 1; // note'), [1]);
    });

    test('marks every line of a block comment', () {
      expect(_find('a;\n/* one\n two */\nb;'), [2, 3]);
    });

    test('handles a nested block comment', () {
      expect(_find('/* a /* b */ still */ c;\nd;'), [1]);
    });

    test('ignores comment markers inside strings', () {
      expect(_find("const a = 'https://x'; const b = \"//\";"), isEmpty);
    });

    test('ignores comment markers inside raw strings', () {
      expect(_find(r"const a = r'// \'; // real"), [1]);
    });

    test('ignores comment markers inside triple-quoted strings', () {
      expect(_find("const a = '''\n// x\n/* y */\n''';\n// z"), [5]);
    });

    test('scans code inside an interpolation', () {
      expect(_find(r"const a = '${b /* c */}';"), [1]);
    });

    test('handles braces inside an interpolation', () {
      expect(_find(r"const a = '${ {1: 2}[1] }'; // c"), [1]);
    });

    test('handles a nested string in an interpolation', () {
      expect(_find('const a = \'\${"// x"}\';'), isEmpty);
    });

    test('treats an r after an identifier as part of the name', () {
      expect(_find("bar'x'; // c"), [1]);
    });

    test('handles an escaped quote', () {
      expect(_find(r"const a = 'it\'s // fine';"), isEmpty);
    });

    test('recovers from an unterminated single-line string', () {
      expect(_find("const a = 'open\n// c"), [2]);
    });

    test('handles an unterminated block comment and string at the end', () {
      expect(_find('a; /* open'), [1]);
      expect(_find("const a = '''open"), isEmpty);
    });

    test('returns nothing for empty input', () {
      expect(commentLineNumbers(const []), isEmpty);
    });
  });
}

import 'line_matches.dart';

final _textLiteral = RegExp('(?<![\\w.])Text\\(\\s*r?[\'"]');

List<int> textLiteralLineNumbers(List<String> lines) =>
    regexLineNumbers(lines, _textLiteral);

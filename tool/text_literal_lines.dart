final _textLiteral = RegExp('(?<![\\w.])Text\\(\\s*r?[\'"]');
const _newline = '\n';

List<int> textLiteralLineNumbers(List<String> lines) {
  final text = lines.join(_newline);
  return [
    for (final match in _textLiteral.allMatches(text))
      _newline.allMatches(text.substring(0, match.start)).length + 1,
  ];
}

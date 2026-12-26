const _newline = '\n';

typedef LineMatch = ({int line, RegExpMatch match});

List<LineMatch> matchesWithLines(String text, RegExp pattern) {
  final found = <LineMatch>[];
  var line = 1;
  var scanned = 0;
  for (final match in pattern.allMatches(text)) {
    line += _newline.allMatches(text.substring(scanned, match.start)).length;
    scanned = match.start;
    found.add((line: line, match: match));
  }
  return found;
}

List<int> regexLineNumbers(List<String> lines, RegExp pattern) => [
  for (final found in matchesWithLines(lines.join(_newline), pattern))
    found.line,
];

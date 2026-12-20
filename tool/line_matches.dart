const _newline = '\n';

List<int> regexLineNumbers(List<String> lines, RegExp pattern) {
  final text = lines.join(_newline);
  final numbers = <int>[];
  var line = 1;
  var scanned = 0;
  for (final match in pattern.allMatches(text)) {
    line += _newline.allMatches(text.substring(scanned, match.start)).length;
    scanned = match.start;
    numbers.add(line);
  }
  return numbers;
}

final _directionalPattern = RegExp(
  r'(?<![\w.])(?:EdgeInsets\.only|Positioned)\('
  r'(?:[^()]|\([^()]*\))*?(?<![\w.])(?:left|right)\s*:'
  r'|(?<![\w.])EdgeInsets\.fromLTRB\('
  r'|\bAlignment\.(?:centerLeft|centerRight|topLeft|topRight|bottomLeft|bottomRight)\b'
  r'|\bTextAlign\.(?:left|right)\b',
);

List<int> directionalLineNumbers(List<String> lines) {
  final text = lines.join('\n');
  return [
    for (final match in _directionalPattern.allMatches(text))
      '\n'.allMatches(text.substring(0, match.start)).length + 1,
  ];
}

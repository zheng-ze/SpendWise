const directivePrefix = r'(?:^\s*(?:import|export)\s+|\bif\s*\([^)]*\)\s*)';

final _designSystemImport = RegExp(
  directivePrefix + r"'package:flutter/(material|cupertino)\.dart'",
);

List<int> mixedDesignSystemLines(List<String> lines) {
  final firstLine = <String, int>{};
  for (var i = 0; i < lines.length; i++) {
    final match = _designSystemImport.firstMatch(lines[i]);
    if (match != null) firstLine.putIfAbsent(match.group(1)!, () => i + 1);
  }
  if (firstLine.length < 2) return const [];
  return [firstLine.values.reduce((a, b) => a > b ? a : b)];
}

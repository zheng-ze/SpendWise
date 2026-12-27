const directivePrefix = r'(?:^\s*(?:import|export)\s+|\bif\s*\([^)]*\)\s*)';

const _quote = '[\'"]';
const _libraryPrefix =
    r'(?:^\s*(?:import|export)\s+|\bif\s*\(\s*dart\.[^)]*\)\s*)';
const _flowSupport =
    r'\.\./support/(?:flow_test|expectations|ledger_queries|seed|robots/\w+_robot)';

final flowImportOutsideAllowlist = RegExp(
  '$_libraryPrefix$_quote'
  '(?!dart:|package:(?:domain|test_support)/|$_flowSupport\\.dart$_quote)',
);

final _designSystemImport = RegExp(
  "$directivePrefix'package:(material|cupertino)_ui/",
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

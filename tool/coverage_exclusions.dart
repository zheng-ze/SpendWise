const _generatedSuffix = '.g.dart';
const _constantsSuffix = 'constants.dart';
const _entryPoint = 'lib/main.dart';
const _uiRoot = 'lib/ui/';
const _excludedUiDirectories = ['lib/ui/theme/', 'lib/ui/money/'];
const _excludedUiSuffixes = [
  '_screen.dart',
  '_sheet.dart',
  '_view.dart',
  '_card.dart',
  '_row.dart',
  '_tile.dart',
  '_rows.dart',
  '_section.dart',
  '_sections.dart',
  '_picker.dart',
  '_chart.dart',
  '_bar.dart',
  '_form.dart',
];

/// Whether a source file, given as a path inside its package such as `lib/ui/x_card.dart`, is
/// excluded from coverage figures and the edited-file coverage requirement.
bool isCoverageExcluded(String libraryPath) {
  if (libraryPath.endsWith(_generatedSuffix)) return true;
  if (libraryPath.endsWith(_constantsSuffix)) return true;
  if (libraryPath == _entryPoint) return true;
  if (!libraryPath.startsWith(_uiRoot)) return false;
  if (_excludedUiDirectories.any(libraryPath.startsWith)) return true;
  return _excludedUiSuffixes.any(libraryPath.endsWith);
}

final _blockComment = RegExp(r'/\*[\s\S]*?\*/');
final _lineComment = RegExp(r'//.*');
final _singleQuoted = RegExp(r"'(?:\\.|[^'\\\n])*'");
final _doubleQuoted = RegExp(r'"(?:\\.|[^"\\\n])*"');
final _typedef = RegExp(r'\btypedef\b[^;]*;');
final _constDeclaration = RegExp(r'^const\s[^;=]*=[^;]*;', multiLine: true);
final _arrow = RegExp(r'=>');
final _functionBody = RegExp(r'\)\s*(async\*?|sync\*)?\s*\{');
final _accessorBody = RegExp(r'\b(get|set)\s+\w+\s*\{');

/// Whether Dart source contains code the VM can execute. Enums, typedefs, abstract contracts and
/// constant constructors and top-level constants have no coverable lines, so a missing coverage record is expected for them.
bool hasExecutableCode(String source) {
  final text = source
      .replaceAll(_blockComment, '')
      .replaceAll(_lineComment, '')
      .replaceAll(_singleQuoted, '""')
      .replaceAll(_doubleQuoted, '""')
      .replaceAll(_typedef, '')
      .replaceAll(_constDeclaration, '');
  if (_arrow.hasMatch(text)) return true;
  if (_functionBody.hasMatch(text)) return true;
  if (_accessorBody.hasMatch(text)) return true;
  return _hasInitializer(text);
}

bool _hasInitializer(String text) {
  var parenDepth = 0;
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (char == '(') parenDepth++;
    if (char == ')') parenDepth--;
    if (parenDepth != 0 || char != '=') continue;
    final before = i > 0 ? text[i - 1] : '';
    final after = i + 1 < text.length ? text[i + 1] : '';
    if ('=!<>'.contains(before) || after == '=') continue;
    return true;
  }
  return false;
}

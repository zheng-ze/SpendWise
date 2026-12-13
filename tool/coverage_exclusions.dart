const _generatedSuffix = '.g.dart';
const _constantsSuffix = 'constants.dart';
const _uiRoot = 'lib/ui/';
const _excludedUiDirectories = ['lib/ui/theme/', 'lib/ui/money/'];
const _excludedUiSuffixes = [
  '_screen.dart',
  '_sheet.dart',
  '_view.dart',
  '_card.dart',
  '_row.dart',
  '_rows.dart',
  '_section.dart',
  '_sections.dart',
  '_picker.dart',
  '_chart.dart',
  '_bar.dart',
];

/// Whether a source file, given as a path inside its package such as `lib/ui/x_card.dart`, is
/// excluded from coverage figures and the edited-file coverage requirement.
bool isCoverageExcluded(String libraryPath) {
  if (libraryPath.endsWith(_generatedSuffix)) return true;
  if (libraryPath.endsWith(_constantsSuffix)) return true;
  if (!libraryPath.startsWith(_uiRoot)) return false;
  if (_excludedUiDirectories.any(libraryPath.startsWith)) return true;
  return _excludedUiSuffixes.any(libraryPath.endsWith);
}

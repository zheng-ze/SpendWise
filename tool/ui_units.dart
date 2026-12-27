const uiRoot = 'app/lib/ui/';
const _importRoot = 'app/lib/import/';

const _shellUnit = 'shell';
const _moneyUnit = 'money';
const _commonUnit = 'common';
const _baseUnits = {
  'format',
  'theme',
  'strings',
  'symbol_map',
  'symbol_map.dart',
};
const _shellRank = 4;
const _moneyRank = 3;
const _featureRank = 2;
const _commonRank = 1;
const baseUiRank = 0;

bool isUi(String path) => path.startsWith(uiRoot);

String uiUnit(String path) => path.substring(uiRoot.length).split('/').first;

int uiRank(String unit) {
  if (_baseUnits.contains(unit)) return baseUiRank;
  return switch (unit) {
    _shellUnit => _shellRank,
    _moneyUnit => _moneyRank,
    _commonUnit => _commonRank,
    _ => _featureRank,
  };
}

String? featureRootOf(String path) {
  if (path.startsWith(_importRoot)) return _importRoot;
  if (!isUi(path)) return null;
  final unit = uiUnit(path);
  if (uiRank(unit) != _featureRank) return null;
  final root = '$uiRoot$unit/';
  return path.startsWith(root) ? root : null;
}

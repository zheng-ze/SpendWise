import 'ui_units.dart';

export 'ui_units.dart' show isUi, uiRoot;

const _integrationTestRoot = 'app/integration_test/';
const unitTestRoots = [
  'app/test/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
  'packages/test_support/test/',
];
const List<String> allTestRoots = [
  ...unitTestRoots,
  'packages/spendwise_lints/test/',
  _integrationTestRoot,
];
const List<String> testRoots = [...allTestRoots, 'tool/test/'];

const _lintPluginLibRoot = 'packages/spendwise_lints/lib/';
const List<String> allLibRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
  _lintPluginLibRoot,
];
const formatSeam = ['app/lib/ui/format/'];
const allSourceRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'packages/',
];
const domainAndAnalysisRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
];
const List<String> allCodeRoots = [...allLibRoots, ...allTestRoots];
const List<String> domainAndAnalysisCodeRoots = [
  ...domainAndAnalysisRoots,
  'packages/domain/test/',
  'packages/analysis/test/',
];
const uiTestRoot = 'app/test/ui/';
const flowRoots = ['app/integration_test/flows/'];
const List<String> uiRoots = [uiRoot];
const bootRoots = ['app/lib/boot/'];
const uiUnreachableRoots = [
  'app/lib/persistence/',
  'app/lib/import/',
  'app/lib/ledger/',
];
const layeredPackageRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
];
const persistenceSeams = ['app/lib/boot/', 'app/lib/persistence/'];
const widgetSeams = ['app/lib/ui/', 'app/lib/main.dart'];
const flutterRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'packages/ocr/lib/',
  'packages/ocr/test/',
];
const themeSeam = ['app/lib/ui/theme/'];
const sheetSeam = ['app/lib/ui/common/sheets/'];
const appLibRoots = ['app/lib/'];
const xmlNamespaceSeam = ['app/test/support/xlsx_namespaces.dart'];
const configSeam = ['app/lib/boot/app_config.dart'];
const databaseSeam = ['app/lib/persistence/database/'];
const appAndAnalysisLibRoots = ['app/lib/', 'packages/analysis/lib/'];
const boundarySeams = [
  'app/lib/main.dart',
  'app/lib/boot/app_boot.dart',
  'app/lib/ledger/analysis_cache.dart',
  'app/lib/persistence/store/drift_store_scheduling.dart',
  'packages/domain/lib/src/ledger_state/mutators/ledger_state_transaction.dart',
];
final List<String> seamRoots = [
  for (final root in allLibRoots)
    if (root != _lintPluginLibRoot) root,
];
final List<String> seamRootsWithoutOcr = [
  for (final root in seamRoots)
    if (root != 'packages/ocr/lib/') root,
];
const platformInfoSeam = 'app/lib/boot/platform_info.dart';
const nativeConnectionSeam =
    'app/lib/persistence/database/database_connection_native.dart';
const allDartRoots = [
  'app/lib/',
  'app/test/',
  'app/integration_test/',
  'app/tool/',
  'packages/',
  'tool/',
];
const clockSeam = 'app/lib/boot/clock_providers.dart';

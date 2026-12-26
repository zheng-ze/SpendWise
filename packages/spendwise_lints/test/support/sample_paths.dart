const checkedPackageRoot = '/home/pkg';

const domainFile = '$checkedPackageRoot/packages/domain/lib/src/sample.dart';
const analysisFile = '$checkedPackageRoot/packages/analysis/lib/sample.dart';
const ocrFile = '$checkedPackageRoot/packages/ocr/lib/src/sample.dart';
const testSupportFile =
    '$checkedPackageRoot/packages/test_support/lib/sample.dart';

const appFile = '$checkedPackageRoot/app/lib/ledger/sample.dart';
const uiFile = '$checkedPackageRoot/app/lib/ui/sample.dart';
const String projectFile = uiFile;
const formatFile = '$checkedPackageRoot/app/lib/ui/format/sample.dart';
const nonUiAppFile = '$checkedPackageRoot/app/lib/boot/sample.dart';
const bootFile = '$checkedPackageRoot/app/lib/boot/clock_providers.dart';
const settingsFile = '$checkedPackageRoot/app/lib/settings/sample.dart';
const mappersFile =
    '$checkedPackageRoot/app/lib/persistence/mappers/sample.dart';
const storeFile = '$checkedPackageRoot/app/lib/persistence/store/sample.dart';
const String driftStoreFile = storeFile;
const loadingSeamFile =
    '$checkedPackageRoot/app/lib/persistence/store/drift_store_loading.dart';
const generatedFile = '$checkedPackageRoot/app/lib/persistence/sample.g.dart';
const generatedMappersFile =
    '$checkedPackageRoot/app/lib/persistence/mappers/sample.g.dart';

const testFile = '$checkedPackageRoot/app/test/sample_test.dart';
const outsideFile = '$checkedPackageRoot/bin/sample.dart';
const uncheckedPathFile = '$checkedPackageRoot/bin/unchecked.dart';

String storeFileFor(String name) =>
    '$checkedPackageRoot/app/lib/persistence/store/$name.dart';

const _libSegment = '/lib/';
const _testSegment = '/test/';
const _generatedSuffix = '.g.dart';
const _uiRoots = ['app/lib/ui/'];

const typeCheckedRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
];

const recoverableFailureRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'app/lib/',
];

const codedEnumRoots = [
  'app/lib/persistence/mappers/',
  'app/lib/settings/',
  'packages/domain/lib/',
];

const mapperSeams = ['app/lib/persistence/mappers/'];

bool isCheckedFile(String path) =>
    (path.contains(_libSegment) || path.contains(_testSegment)) &&
    !path.endsWith(_generatedSuffix);

bool isProductionFile(String path) =>
    path.contains(_libSegment) && !path.endsWith(_generatedSuffix);

bool pathInAny(String path, List<String> seams) => seams.any(path.contains);

bool isUiProductionFile(String path) =>
    isProductionFile(path) && pathInAny(path, _uiRoots);

bool isTypeCheckedFile(String path) =>
    isProductionFile(path) && pathInAny(path, typeCheckedRoots);

bool isMapperFile(String path) => pathInAny(path, mapperSeams);

bool isRecoverableFailureFile(String path) =>
    isProductionFile(path) &&
    pathInAny(path, recoverableFailureRoots) &&
    !isUiProductionFile(path);

bool isCodedEnumFile(String path) =>
    isCheckedFile(path) && pathInAny(path, codedEnumRoots);

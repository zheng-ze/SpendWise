import 'convention_rule.dart';
import 'source_roots.dart';

const _seamsGroup = 'seams';
const _persistenceGroup = 'persistence';
const _isolateCalls =
    r'\bIsolate\.run\b|(?<![.\w])compute'
    '$typeArguments'
    r'\(';

final seamConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'SEAM-1',
    group: _seamsGroup,
    banned: 'Platform, defaultTargetPlatform, kIsWeb and dart:io',
    alternative: 'use PlatformInfo from app/lib/boot/platform_info.dart',
    pattern: RegExp(
      r'\bPlatform\b|\bdefaultTargetPlatform\b|\bkIsWeb\b|dart:io',
    ),
    include: seamRoots,
    exclude: const [platformInfoSeam],
    seamPatterns: {
      nativeConnectionSeam: RegExp(
        r'\bPlatform\b|\bdefaultTargetPlatform\b|\bkIsWeb\b',
      ),
    },
  ),
  ConventionRule(
    id: 'SEAM-2',
    group: _seamsGroup,
    banned: 'Timer and Future.delayed',
    alternative: 'use app_timer.dart in app/lib/boot/app_timer.dart',
    pattern: RegExp(
      r'\bTimer\b|\bFuture'
      '$typeArguments'
      r'\.delayed\b',
    ),
    include: seamRoots,
    exclude: const ['app/lib/boot/app_timer.dart'],
  ),
  ConventionRule(
    id: 'SEAM-3',
    group: _seamsGroup,
    banned: 'print and debugPrint',
    alternative: 'use AppLogger in app/lib/boot/app_logger.dart',
    pattern: RegExp(r'\bdebugPrint\b|(?<![\w.$])print\('),
    include: seamRoots,
    exclude: const ['app/lib/boot/app_logger.dart'],
  ),
  ConventionRule(
    id: 'SEAM-4',
    group: _seamsGroup,
    banned: 'SharedPreferences',
    alternative: 'use app/lib/settings/display_preferences_store.dart',
    pattern: RegExp(r'\bSharedPreferences'),
    include: seamRoots,
    exclude: const ['app/lib/settings/display_preferences_store.dart'],
  ),
  ConventionRule(
    id: 'SEAM-5',
    group: _seamsGroup,
    banned: 'DateFormat and NumberFormat',
    alternative: 'use the format helpers in app/lib/ui/format/',
    pattern: RegExp(r'\b(DateFormat|NumberFormat)\b'),
    include: seamRoots,
    exclude: formatSeam,
  ),
  ConventionRule(
    id: 'SEAM-6',
    group: _seamsGroup,
    banned: 'Uuid(), .v4() and .v5(',
    alternative:
        'use newID() or deriveID from packages/domain/lib/src/ids.dart',
    pattern: RegExp(r'\bUuid\(|\.v[45]\('),
    include: seamRoots,
    exclude: const ['packages/domain/lib/src/ids.dart'],
  ),
  ConventionRule(
    id: 'SEAM-8',
    group: _seamsGroup,
    banned: 'Random',
    alternative:
        'use an injected source; build a token or ID source with Random.secure()',
    pattern: RegExp(r'\bRandom\b'),
    include: seamRoots,
  ),
  ConventionRule(
    id: 'SEAM-9',
    group: _seamsGroup,
    banned: 'Isolate.run and Flutter compute(',
    alternative: 'use runInIsolate in app/lib/boot/compute_runner.dart',
    pattern: RegExp(_isolateCalls),
    include: seamRoots,
    exclude: const ['app/lib/boot/compute_runner.dart'],
    seamPatterns: {
      'app/lib/': RegExp(
        '$_isolateCalls'
        r'|\b[a-z]\w*\.compute'
        '$typeArguments'
        r'\(',
      ),
    },
  ),
  ConventionRule(
    id: 'SEAM-10',
    group: _seamsGroup,
    banned:
        'jsonEncode, jsonDecode, json.encode, json.decode, JsonEncoder and '
        'JsonDecoder',
    alternative: 'use app/lib/persistence/mappers/',
    pattern: RegExp(
      r'\b(jsonEncode|jsonDecode|JsonEncoder|JsonDecoder)\b|'
      r'\bjson\.(encode|decode)\b',
    ),
    include: seamRoots,
    exclude: const ['app/lib/persistence/mappers/'],
  ),
  ConventionRule(
    id: 'DATA-1',
    group: _persistenceGroup,
    banned:
        'customStatement, customSelect, customUpdate, customInsert and customWriteReturning outside app/lib/persistence/database/',
    alternative: 'use typed drift queries',
    pattern: RegExp(
      r'\b(customStatement|customSelect|customUpdate|customInsert|customWriteReturning)\b',
    ),
    include: appLibRoots,
    exclude: databaseSeam,
  ),
  ConventionRule(
    id: 'SEAM-11',
    group: _seamsGroup,
    banned: 'MethodChannel, EventChannel and dart:ffi outside packages/ocr',
    alternative: 'use the OCR package seam in packages/ocr',
    pattern: RegExp(r'\b(MethodChannel|EventChannel)\b|dart:ffi'),
    include: seamRootsWithoutOcr,
  ),
  ConventionRule(
    id: 'SEAM-13',
    group: _seamsGroup,
    banned: 'Process and Process.run',
    alternative: 'none; ban',
    pattern: RegExp(r'\bProcess\b'),
    include: seamRoots,
  ),
];

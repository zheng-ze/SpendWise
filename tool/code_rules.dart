import 'comment_lines.dart';
import 'convention_rule.dart';
import 'source_lines.dart';
import 'source_roots.dart';

const _deprecatedGroup = 'deprecated';
const _errorsGroup = 'errors';
const _typesGroup = 'types';
const _asyncGroup = 'async';

final codeConventionRules = <ConventionRule>[
  const ConventionRule(
    id: 'COMMENT-1',
    group: 'source',
    banned: 'any comment',
    alternative:
        'delete it; name the intent in code, encode a constraint as a check, or record the reason in docs/knowledge; fix a lint instead of suppressing it, or surface the exception to the owner',
    lineFinder: commentLineNumbers,
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'DEPR-3',
    group: _deprecatedGroup,
    banned:
        'import or export of dart:html, dart:js, dart:js_util, dart:mirrors and the other web-only libraries',
    alternative:
        'use package:web or dart:js_interop; dart:mirrors is unsupported in Flutter',
    pattern: RegExp(
      r'''(?:import|export)\s+['"](?:dart:(?:html|js_util|js|mirrors|indexed_db|svg'''
      '''|web_audio|web_gl|web_sql)['"]|package:js/)''',
    ),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'ASYNC-5',
    group: _asyncGroup,
    banned: 'sync file IO in lib',
    alternative: 'use the async variants',
    pattern: RegExp(
      r'\b(readAs(String|Bytes|Lines)|writeAs(String|Bytes)|exists|create|'
      'delete|rename|copy|length|stat|open|list|lastModified|lastAccessed|'
      r'setLastModified|setLastAccessed|resolveSymbolicLinks)Sync\(',
    ),
    include: seamRoots,
  ),
  ConventionRule(
    id: 'ASYNC-6',
    group: _asyncGroup,
    banned: 'sleep() and Isolate.spawn',
    alternative:
        'use Future.delayed through app/lib/boot/app_timer.dart, and '
        'runInIsolate from app/lib/boot/compute_runner.dart',
    pattern: RegExp(r'(?<![.\w])sleep\(|\bIsolate\.spawn\b'),
    include: seamRoots,
  ),
  ConventionRule(
    id: 'ASYNC-7',
    group: _asyncGroup,
    banned: 'Future.then chain',
    alternative: 'use async and await',
    pattern: RegExp(
      r'\.then'
      '$typeArguments'
      r'\(',
    ),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'ERR-1',
    group: _errorsGroup,
    banned: 'catch without an on clause',
    alternative: 'catch a specific type',
    pattern: RegExp(r'^(?!.*\bon\s+[\w<>?,.\s]+?\s+catch\s*\().*\bcatch\s*\('),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'ERR-9',
    group: _errorsGroup,
    banned: 'empty catch block',
    alternative: 'handle the error or rethrow',
    pattern: RegExp(
      r'\bcatch\s*\([^)]*\)\s*\{\s*\}|\}\s*on\s+[\w<>?,.\s]+?\s*\{\s*\}',
    ),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'ERR-2',
    group: _errorsGroup,
    banned: 'a catch clause on type Object outside the boundary files',
    alternative: 'catch a specific type',
    pattern: RegExp(r'\bon\s+Object\b'),
    include: allDartRoots,
    exclude: boundarySeams,
  ),
  ConventionRule(
    id: 'ERR-4',
    group: _errorsGroup,
    banned: 'Future.catchError',
    alternative: 'use try and catch',
    pattern: RegExp(r'\.catchError\s*\('),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'ERR-8',
    group: _errorsGroup,
    banned: 'dart:io exit calls',
    alternative: 'set exitCode and return from main',
    pattern: RegExp(r'(?<![\w.])exit\s*\(|\bio\.exit\s*\('),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'TYPE-6',
    group: _typesGroup,
    banned: 'firstWhere with orElse',
    alternative: 'use firstWhereOrNull',
    lineFinder: whereOrElseLines,
    include: seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-7',
    group: _typesGroup,
    banned: 'cast<T>()',
    alternative: 'use whereType<T>()',
    pattern: RegExp(r'\.cast\s*[<(]'),
    include: seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-10',
    group: _typesGroup,
    banned: 'HashMap and HashSet',
    alternative: 'use LinkedHashMap or Map for deterministic order',
    pattern: RegExp(r'\bHash(Map|Set)\b'),
    include: seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-17',
    group: _typesGroup,
    banned: 'hand-written == and hashCode in app and analysis code',
    alternative: 'use Equatable; domain keeps hand-written equality',
    pattern: RegExp(r'\boperator\s*==|\bint\s+get\s+hashCode\b'),
    include: appAndAnalysisLibRoots,
  ),
];

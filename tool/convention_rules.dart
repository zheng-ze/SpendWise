import 'boundary_lines.dart';
import 'comment_lines.dart';
import 'findings.dart';
import 'i18n_lines.dart';
import 'line_matches.dart';
import 'text_literal_lines.dart';

const dartExtension = '.dart';
const generatedSuffix = '.g.dart';

class ConventionRule {
  const ConventionRule({
    required this.id,
    required this.group,
    required this.banned,
    required this.alternative,
    required this.include,
    this.pattern,
    this.lineFinder,
    this.exclude = const [],
    this.allowedLines = const [],
    this.seamPatterns = const {},
  }) : assert(
         (pattern == null) != (lineFinder == null),
         'a rule sets exactly one of pattern and lineFinder',
       );

  final String id;
  final String group;
  final String banned;
  final String alternative;
  final RegExp? pattern;
  final List<int> Function(List<String> lines)? lineFinder;

  final List<String> include;
  final List<String> exclude;

  final List<String> allowedLines;

  final Map<String, RegExp> seamPatterns;

  String get samplePath => '${include.first}sample.dart';

  bool appliesTo(String path) {
    if (!isSource(path)) return false;
    if (exclude.any(path.startsWith)) return false;
    return include.any(path.startsWith);
  }

  RegExp? patternFor(String? path) {
    if (path == null) return pattern;
    for (final seam in seamPatterns.entries) {
      if (path.startsWith(seam.key)) return seam.value;
    }
    return pattern;
  }

  bool isViolation(String line, {String? path}) {
    final pattern = patternFor(path);
    if (pattern == null || !pattern.hasMatch(line)) return false;
    return !allowedLines.any(line.contains);
  }
}

class Violation {
  const Violation(this.rule, this.path, this.lineNumber);

  final ConventionRule rule;
  final String path;
  final int lineNumber;

  @override
  String toString() =>
      '$path:$lineNumber: [${rule.id}] ${rule.banned}; ${rule.alternative}';
}

List<Violation> violationsIn(
  ConventionRule rule,
  String path,
  List<String> lines,
) {
  if (!rule.appliesTo(path)) return const [];
  final finder = rule.lineFinder;
  if (finder != null) {
    return [for (final number in finder(lines)) Violation(rule, path, number)];
  }
  return [
    for (var i = 0; i < lines.length; i++)
      if (rule.isViolation(lines[i], path: path)) Violation(rule, path, i + 1),
  ];
}

bool isSource(String path) =>
    path.endsWith(dartExtension) && !path.endsWith(generatedSuffix);

const _libRoots = ['app/lib/', 'packages/domain/lib/', 'packages/ocr/lib/'];
const _allLibRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
  'packages/spendwise_lints/lib/',
];
const _testRoots = ['app/test/', 'packages/domain/test/', 'packages/ocr/test/'];
const _allTestRoots = [
  'app/test/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
  'packages/test_support/test/',
  'packages/spendwise_lints/test/',
];
const _datesGroup = 'dates';
const _moneyGroup = 'money';
const _enumsGroup = 'enums';
const _formatSeam = ['app/lib/ui/format/'];
const _allSourceRoots = ['app/lib/', 'app/test/', 'packages/'];
const _domainAndAnalysisRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
];
const _allCodeRoots = [..._allLibRoots, ..._allTestRoots];
const _domainAndAnalysisCodeRoots = [
  ..._domainAndAnalysisRoots,
  'packages/domain/test/',
  'packages/analysis/test/',
];
const _uiRoots = ['app/lib/ui/'];

const _layeredPackageRoots = [
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/domain/test/',
  'packages/analysis/test/',
  'packages/ocr/test/',
];
const _persistenceSeams = ['app/lib/boot/', 'app/lib/persistence/'];
const _widgetSeams = ['app/lib/ui/', 'app/lib/main.dart'];
const _flutterRoots = [
  'app/lib/',
  'app/test/',
  'packages/ocr/lib/',
  'packages/ocr/test/',
];
const _widgetsGroup = 'widgets';
const _lifecycleGroup = 'lifecycle';
const _riverpodGroup = 'riverpod';
const _navigationGroup = 'navigation';
const _deprecatedGroup = 'deprecated';
const _i18nGroup = 'i18n-a11y';
const _themeSeam = ['app/lib/ui/theme/'];
const _sheetSeam = ['app/lib/ui/common/sheets/'];
const _stringsSeam = ['app/lib/ui/strings/'];
const _appLibRoots = ['app/lib/'];
const _seamsGroup = 'seams';
const _securityGroup = 'security';
const _stringsGroup = 'strings';
final _inlineRegExpPattern = RegExp(
  r'(?<!^final\s+(?:RegExp\s+)?\w+\s*=\s*)\bRegExp\(',
  multiLine: true,
);
const _secretNames = 'token|password|secret|apikey|credential';
const _callArguments = r'(?:[^()]|\([^()]*\))*?';
const _secretNamesWithPii = '$_secretNames|payload|email';
const _nestingDepth = 3;

String _withinCall(String target) {
  var found = '$_callArguments(?:$target)';
  for (var depth = 0; depth < _nestingDepth; depth++) {
    found = '$_callArguments(?:$target|\\($found)';
  }
  return found;
}

final _loggedSecretPattern = RegExp(
  '(?:\\bdeveloper\\.log|logger\\.\\w+)\\(${_withinCall(_secretNamesWithPii)}',
  caseSensitive: false,
);
final _builtUriPattern = RegExp(r'Uri\.parse\(' + _withinCall(r'\+|\$'));
final _hardcodedSecretPattern = RegExp(
  """($_secretNames|passwd|privatekey)\\s*[:=]\\s*r?['"][^'"]{4,}['"]|['"]https://""",
  caseSensitive: false,
);
const _xmlNamespaceSeam = ['app/test/support/xlsx_namespaces.dart'];
const _configSeam = ['app/lib/boot/app_config.dart'];
const _errorsGroup = 'errors';
const _typesGroup = 'types';
const _asyncGroup = 'async';
const _persistenceGroup = 'persistence';
const _databaseSeam = ['app/lib/persistence/database/'];
const _appAndAnalysisLibRoots = ['app/lib/', 'packages/analysis/lib/'];
const _boundarySeams = [
  'app/lib/main.dart',
  'app/lib/boot/app_boot.dart',
  'app/lib/ledger/analysis_cache.dart',
  'app/lib/persistence/store/drift_store_scheduling.dart',
  'packages/domain/lib/src/ledger_state/mutators/ledger_state_transaction.dart',
];

const _seamRoots = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/ocr/lib/',
  'packages/test_support/lib/',
];
const _seamRootsWithoutOcr = [
  'app/lib/',
  'packages/domain/lib/',
  'packages/analysis/lib/',
  'packages/test_support/lib/',
];
const _platformInfoSeam = 'app/lib/boot/platform_info.dart';
const _nativeConnectionSeam =
    'app/lib/persistence/database/database_connection_native.dart';
const allDartRoots = [
  'app/lib/',
  'app/test/',
  'app/tool/',
  'packages/',
  'tool/',
];

final conventionRules = <ConventionRule>[
  ConventionRule(
    id: 'MONEY-1',
    group: _moneyGroup,
    banned: 'double in domain and analysis code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bdouble\b'),
    include: _domainAndAnalysisCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-2',
    group: _moneyGroup,
    banned: 'num in lib code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bnum\b'),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-4',
    group: _moneyGroup,
    banned: 'toStringAsFixed outside app/lib/ui/format/',
    alternative: 'use the formatting helpers in money_format.dart',
    pattern: RegExp(r'\.toStringAsFixed\('),
    include: _allCodeRoots,
    exclude: _formatSeam,
  ),
  ConventionRule(
    id: 'MONEY-8',
    group: _moneyGroup,
    banned: 'int.parse, double.parse and num.parse',
    alternative: 'use tryParse, and Decimal.tryParse for money',
    pattern: RegExp(r'\b(int|double|num)\.parse\('),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-9',
    group: _moneyGroup,
    banned:
        'double.parse(controller.text) and decimal-point FilteringTextInputFormatter regexes for amounts',
    alternative: 'use app/lib/ui/format/amount_parse.dart',
    pattern: RegExp(
      r'double\.(parse|tryParse)\([^)]*\.text\)|FilteringTextInputFormatter\.allow\([^)]*\\\.',
    ),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-12',
    group: _moneyGroup,
    banned: 'currency-symbol string literal',
    alternative: 'use money_format.dart',
    pattern: RegExp(r'[€£¥]|\bS\$(?![\w{])'),
    include: _allCodeRoots,
    exclude: const ['app/lib/ui/format/money_format.dart'],
  ),
  ConventionRule(
    id: 'MONEY-13',
    group: _moneyGroup,
    banned: 'RealColumn for money in the drift schema',
    alternative: 'use a text-encoded Decimal column',
    pattern: RegExp(r'\bRealColumn\b|\breal\(\)'),
    include: const ['app/lib/persistence/', 'app/test/persistence/'],
  ),
  ConventionRule(
    id: 'ENUM-4',
    group: _enumsGroup,
    banned: 'values.firstWhere to decode an enum',
    alternative: 'use fromCode',
    pattern: RegExp(r'\.values\.(firstWhere|singleWhere|firstWhereOrNull)\('),
    include: _allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-1',
    group: _datesGroup,
    banned: '.toUtc()',
    alternative: 'use startOfDayUtc',
    pattern: RegExp(r'\.toUtc\(\)'),
    include: _allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-2',
    group: _datesGroup,
    banned: '.toLocal()',
    alternative:
        'use startOfDayUtc and display-layer formatting in app/lib/ui/format/date_format.dart',
    pattern: RegExp(r'\.toLocal\(\)'),
    include: _allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-3',
    group: _datesGroup,
    banned: 'local DateTime(...) constructor',
    alternative:
        'use DateTime.utc(...) or startOfDayUtc, and the injected clock',
    pattern: RegExp(r'(?<![\w.])DateTime\('),
    include: _allSourceRoots,
    exclude: const [
      'app/lib/ui/shell/day_ticker.dart',
      'packages/test_support/lib/src/local_time.dart',
    ],
  ),
  ConventionRule(
    id: 'DATE-4',
    group: _datesGroup,
    banned: 'DateTime.parse and DateTime.tryParse',
    alternative:
        'use a parser in the mappers seam that returns startOfDayUtc dates',
    pattern: RegExp(r'\bDateTime\.(try)?[pP]arse\b'),
    include: _allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-5',
    group: _datesGroup,
    banned: 'DateTime.now() outside the boot clock',
    alternative: 'use an injected clock',
    pattern: RegExp(r'\bDateTime\.now\b'),
    include: _allSourceRoots,
    exclude: const ['app/lib/boot/providers.dart'],
  ),
  ConventionRule(
    id: 'DATE-8',
    group: _datesGroup,
    banned: 'DateTime.now().millisecondsSinceEpoch as an ID or time source',
    alternative: 'use the injected clock and newID()',
    pattern: RegExp(r'DateTime\.now\(\)\.(milli|micro)secondsSinceEpoch'),
    include: _allSourceRoots,
  ),
  ConventionRule(
    id: 'BOUND-2',
    group: boundariesGroup,
    banned: 'Flutter, dart:ui or dart:io import in domain and analysis code',
    alternative: 'keep domain and analysis pure Dart',
    pattern: RegExp(directivePrefix + r"'(?:package:flutter|dart:(?:ui|io))"),
    include: _domainAndAnalysisRoots,
  ),
  ConventionRule(
    id: 'WIDG-2',
    group: _widgetsGroup,
    banned: 'IntrinsicHeight and IntrinsicWidth',
    alternative: 'use explicit sizes or a Table or Row with crossAxisAlignment',
    pattern: RegExp(r'(?<!\w)Intrinsic(Height|Width)\b'),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'WIDG-3',
    group: _widgetsGroup,
    banned: 'shrinkWrap: true',
    alternative: 'use a bounded list or slivers',
    pattern: RegExp(r'\bshrinkWrap:\s*true\b'),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'WIDG-6',
    group: _widgetsGroup,
    banned:
        'Opacity, BackdropFilter, ClipPath, ShaderMask, ColorFiltered and '
        'ImageFiltered',
    alternative:
        'use AnimatedOpacity, FadeTransition, color alpha or DecoratedBox',
    pattern: RegExp(
      r'(?<![\w.])(Opacity|BackdropFilter|ClipPath|ShaderMask|ColorFiltered|'
      r'ImageFiltered)\(',
    ),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'LIFE-10',
    group: _lifecycleGroup,
    banned: 'MediaQuery.of(context)',
    alternative:
        'use MediaQuery.sizeOf, viewInsetsOf or paddingOf, which rebuild only when that one property changes',
    pattern: RegExp(r'\bMediaQuery\.of\('),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'RIVER-2',
    group: _riverpodGroup,
    banned: 'StateProvider and StateNotifierProvider',
    alternative: 'use NotifierProvider',
    pattern: RegExp(r'\b(StateProvider|StateNotifierProvider)\b'),
    include: _appLibRoots,
  ),
  ConventionRule(
    id: 'RIVER-3',
    group: _riverpodGroup,
    banned: 'ChangeNotifierProvider',
    alternative: 'use NotifierProvider',
    pattern: RegExp(r'\bChangeNotifierProvider\b'),
    include: _appLibRoots,
  ),
  ConventionRule(
    id: 'RIVER-8',
    group: _riverpodGroup,
    banned: 'ProviderContainer in lib',
    alternative: 'use the provider scope through WidgetRef or Ref',
    pattern: RegExp(r'\bProviderContainer\b'),
    include: _appLibRoots,
  ),
  ConventionRule(
    id: 'lint-suppression',
    group: 'source',
    banned: 'ignore or ignore_for_file comment',
    alternative: 'fix the lint or surface the exception to the owner',
    pattern: RegExp(r'//\s*ignore(_for_file)?:'),
    include: _libRoots,
  ),
  ConventionRule(
    id: 'SEC-2',
    group: _securityGroup,
    banned: 'md5 and sha1',
    alternative: 'use a current hash such as sha256',
    pattern: RegExp(r'\b(md5|sha1)\b', caseSensitive: false),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-3',
    group: _securityGroup,
    banned: 'badCertificateCallback',
    alternative: 'use none; ban',
    pattern: RegExp(r'\bbadCertificateCallback\b'),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-4',
    group: _securityGroup,
    banned: 'plain http:// URL',
    alternative: 'use https://',
    pattern: RegExp(r"""['"]http://"""),
    include: _allCodeRoots,
    exclude: _xmlNamespaceSeam,
  ),
  ConventionRule(
    id: 'SEC-5',
    group: _securityGroup,
    banned:
        'hardcoded keys, passwords, tokens and URLs outside app/lib/boot/app_config.dart',
    alternative: 'use --dart-define through one config seam',
    lineFinder: (lines) => regexLineNumbers(lines, _hardcodedSecretPattern),
    include: _allLibRoots,
    exclude: _configSeam,
  ),
  ConventionRule(
    id: 'SEC-6',
    group: _securityGroup,
    banned: 'a secret-named column in the drift schema',
    alternative: 'use a platform keychain wrapper',
    pattern: RegExp(
      '\\bget\\s+\\w*($_secretNames)\\w*\\s*=>',
      caseSensitive: false,
    ),
    include: _databaseSeam,
  ),
  ConventionRule(
    id: 'SEC-7',
    group: _securityGroup,
    banned: 'logging tokens, passwords, payloads or PII',
    alternative: 'log an error type only',
    lineFinder: (lines) => regexLineNumbers(lines, _loggedSecretPattern),
    include: _allLibRoots,
  ),
  ConventionRule(
    id: 'SEC-8',
    group: _securityGroup,
    banned: 'string-concatenated or interpolated Uri.parse',
    alternative: 'use Uri(...) or Uri.https',
    lineFinder: (lines) => regexLineNumbers(lines, _builtUriPattern),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-10',
    group: _securityGroup,
    banned: 'WebView with unrestricted JavaScript',
    alternative: 'restrict it',
    pattern: RegExp(
      r'Java[sS]criptMode\.unrestricted|javaScriptEnabled\s*:\s*true',
    ),
    include: _allCodeRoots,
  ),
  ConventionRule(
    id: 'STR-2',
    group: _stringsGroup,
    banned: 'RegExp( outside a top-level final',
    alternative: 'use a top-level final',
    lineFinder: (lines) => regexLineNumbers(lines, _inlineRegExpPattern),
    include: _allLibRoots,
  ),
  ConventionRule(
    id: 'golden-test',
    group: 'source',
    banned: 'golden test during the UI revamp',
    alternative: 'test behavior, not visuals',
    pattern: RegExp(r'matchesGoldenFile|goldenFileComparator'),
    include: _testRoots,
  ),
  ConventionRule(
    id: 'BOUND-1',
    group: boundariesGroup,
    banned: 'app/lib/ui import from ledger/ or settings/',
    alternative:
        'read through a view model in the owning feature; only settings/display_preferences.dart is allowed',
    pattern: RegExp(
      directivePrefix + r"'package:spendwise/(?:ledger|settings)/",
    ),
    include: _uiRoots,
    allowedLines: const [
      "package:spendwise/settings/display_preferences.dart'",
    ],
  ),
  ConventionRule(
    id: 'BOUND-3',
    group: boundariesGroup,
    banned:
        'a package importing a package above or beside it in the layer order',
    alternative: 'depend downward only: app, then analysis, then domain',
    pattern: RegExp(directivePrefix + r"'package:(?:analysis|ocr|spendwise)/"),
    include: _layeredPackageRoots,
    seamPatterns: {
      'packages/analysis/': RegExp(
        directivePrefix + r"'package:(?:ocr|spendwise)/",
      ),
      'packages/ocr/': RegExp(
        directivePrefix + r"'package:(?:domain|analysis|spendwise)/",
      ),
    },
  ),
  ConventionRule(
    id: 'BOUND-6',
    group: boundariesGroup,
    banned:
        'persistence or drift import outside app/lib/boot/ and app/lib/persistence/',
    alternative:
        'depend on the domain contracts and register the store in app/lib/boot/',
    pattern: RegExp(
      directivePrefix + r"'package:(?:spendwise/persistence/|drift/)",
    ),
    include: _appLibRoots,
    exclude: _persistenceSeams,
  ),
  ConventionRule(
    id: 'BOUND-7',
    group: boundariesGroup,
    banned:
        'package:flutter/material.dart and cupertino.dart imported in one file',
    alternative: 'use one design system per file',
    lineFinder: mixedDesignSystemLines,
    include: _flutterRoots,
  ),
  ConventionRule(
    id: 'BOUND-18',
    group: boundariesGroup,
    banned:
        'Flutter widget library import outside app/lib/ui/ and app/lib/main.dart',
    alternative: 'keep widgets and rendering in app/lib/ui/',
    pattern: RegExp(
      directivePrefix +
          r"'package:flutter/(?:material|widgets|cupertino|rendering|painting)\.dart'",
    ),
    include: _appLibRoots,
    exclude: _widgetSeams,
  ),
  ConventionRule(
    id: 'NAV-5',
    group: _navigationGroup,
    banned:
        'showDialog, showModalBottomSheet, showCupertinoDialog, showCupertinoModalPopup, showBottomSheet and showGeneralDialog',
    alternative: 'use AppSheet or the destructive confirmation helper',
    pattern: RegExp(
      r'\b(showDialog|showModalBottomSheet|showCupertinoDialog|showCupertinoModalPopup|showBottomSheet|showGeneralDialog)\b',
    ),
    include: _uiRoots,
    exclude: _sheetSeam,
  ),
  ConventionRule(
    id: 'NAV-6',
    group: _navigationGroup,
    banned: 'WillPopScope',
    alternative: 'use PopScope',
    pattern: RegExp(r'\bWillPopScope\b'),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'I18N-1',
    group: _i18nGroup,
    banned:
        'EdgeInsets.only(left/right), EdgeInsets.fromLTRB, Alignment left and right constants, TextAlign.left/right and Positioned(left/right)',
    alternative:
        'use EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start/end and PositionedDirectional',
    lineFinder: directionalLineNumbers,
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'I18N-2',
    group: _i18nGroup,
    banned: 'hardcoded TextDirection.ltr',
    alternative: 'use the ambient Directionality',
    pattern: RegExp(r'\bTextDirection\.ltr\b'),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'I18N-9',
    group: _i18nGroup,
    banned: 'ExcludeSemantics',
    alternative: 'label the widget instead',
    pattern: RegExp(r'\bExcludeSemantics\b'),
    include: _uiRoots,
  ),
  ConventionRule(
    id: 'I18N-10',
    group: _i18nGroup,
    banned:
        'a fixed fontSize outside the theme, TextScaler.noScaling and textScaleFactor',
    alternative: 'use the text styles in app/lib/ui/theme and TextScaler',
    pattern: RegExp(
      r'(?<![\w.])fontSize\s*:|\bTextScaler\.noScaling\b|\btextScaleFactor\b',
    ),
    include: _uiRoots,
    exclude: _themeSeam,
  ),
  ConventionRule(
    id: 'I18N-3',
    group: _i18nGroup,
    banned: 'hardcoded user-visible Text string literal',
    alternative: 'use the constants in app/lib/ui/strings/',
    lineFinder: textLiteralLineNumbers,
    include: _uiRoots,
    exclude: _stringsSeam,
  ),
  ConventionRule(
    id: 'I18N-4',
    group: _i18nGroup,
    banned: 'toUpperCase and toLowerCase for display',
    alternative: 'use a locale-aware helper in app/lib/ui/format/',
    pattern: RegExp(r'\.(toUpperCase|toLowerCase)\('),
    include: _uiRoots,
    exclude: _formatSeam,
  ),
  ConventionRule(
    id: 'I18N-12',
    group: _i18nGroup,
    banned: 'Color(0x...) literal outside app/lib/ui/theme/',
    alternative: 'use a SpendwiseColors token',
    pattern: RegExp(r'\bColor\(\s*0x'),
    include: _uiRoots,
    exclude: _themeSeam,
  ),
  ConventionRule(
    id: 'COMMENT-1',
    group: 'source',
    banned: 'any comment',
    alternative:
        'delete it; name the intent in code, encode a constraint as a check, or record the reason in docs/knowledge',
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
      r'''|web_audio|web_gl|web_sql)['"]|package:js/)''',
    ),
    include: allDartRoots,
  ),
  ConventionRule(
    id: 'DEPR-4',
    group: _deprecatedGroup,
    banned: 'a bare or import-prefixed compute( call',
    alternative: 'use runInIsolate from app/lib/boot/compute_runner.dart',
    pattern: RegExp(r'(?<![.\w])compute\(|\b[a-z]\w*\.compute\('),
    include: _appLibRoots,
  ),
  ConventionRule(
    id: 'SEAM-1',
    group: _seamsGroup,
    banned: 'Platform, defaultTargetPlatform, kIsWeb and dart:io',
    alternative: 'use PlatformInfo from app/lib/boot/platform_info.dart',
    pattern: RegExp(
      r'\bPlatform\b|\bdefaultTargetPlatform\b|\bkIsWeb\b|dart:io',
    ),
    include: _seamRoots,
    exclude: const [_platformInfoSeam],
    seamPatterns: {
      _nativeConnectionSeam: RegExp(
        r'\bPlatform\b|\bdefaultTargetPlatform\b|\bkIsWeb\b',
      ),
    },
  ),
  ConventionRule(
    id: 'SEAM-2',
    group: _seamsGroup,
    banned: 'Timer and Future.delayed',
    alternative: 'use app_timer.dart in app/lib/boot/app_timer.dart',
    pattern: RegExp(r'\bTimer\b|\bFuture\.delayed\b'),
    include: _seamRoots,
    exclude: const ['app/lib/boot/app_timer.dart'],
  ),
  ConventionRule(
    id: 'SEAM-3',
    group: _seamsGroup,
    banned: 'print and debugPrint',
    alternative: 'use AppLogger in app/lib/boot/app_logger.dart',
    pattern: RegExp(r'\bdebugPrint\b|(?<![\w.$])print\('),
    include: _seamRoots,
    exclude: const ['app/lib/boot/app_logger.dart'],
  ),
  ConventionRule(
    id: 'SEAM-4',
    group: _seamsGroup,
    banned: 'SharedPreferences',
    alternative: 'use app/lib/settings/display_preferences_store.dart',
    pattern: RegExp(r'\bSharedPreferences'),
    include: _seamRoots,
    exclude: const ['app/lib/settings/display_preferences_store.dart'],
  ),
  ConventionRule(
    id: 'SEAM-5',
    group: _seamsGroup,
    banned: 'DateFormat and NumberFormat',
    alternative: 'use the format helpers in app/lib/ui/format/',
    pattern: RegExp(r'\b(DateFormat|NumberFormat)\b'),
    include: _seamRoots,
    exclude: _formatSeam,
  ),
  ConventionRule(
    id: 'SEAM-6',
    group: _seamsGroup,
    banned: 'Uuid(), .v4() and .v5(',
    alternative:
        'use newID() or deriveID from packages/domain/lib/src/ids.dart',
    pattern: RegExp(r'\bUuid\(|\.v[45]\('),
    include: _seamRoots,
    exclude: const ['packages/domain/lib/src/ids.dart'],
  ),
  ConventionRule(
    id: 'SEAM-8',
    group: _seamsGroup,
    banned: 'Random',
    alternative:
        'use an injected source; build a token or ID source with Random.secure()',
    pattern: RegExp(r'\bRandom\b'),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'SEAM-9',
    group: _seamsGroup,
    banned: 'Isolate.run and Flutter compute(',
    alternative: 'use runInIsolate in app/lib/boot/compute_runner.dart',
    pattern: RegExp(r'\bIsolate\.run\b|(?<![.\w])compute\('),
    include: _seamRoots,
    exclude: const ['app/lib/boot/compute_runner.dart'],
  ),
  ConventionRule(
    id: 'SEAM-10',
    group: _seamsGroup,
    banned: 'jsonEncode and jsonDecode',
    alternative: 'use app/lib/persistence/mappers/',
    pattern: RegExp(r'\b(jsonEncode|jsonDecode)\b'),
    include: _seamRoots,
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
    include: _appLibRoots,
    exclude: _databaseSeam,
  ),
  ConventionRule(
    id: 'SEAM-11',
    group: _seamsGroup,
    banned: 'MethodChannel, EventChannel and dart:ffi outside packages/ocr',
    alternative: 'use the OCR package seam in packages/ocr',
    pattern: RegExp(r'\b(MethodChannel|EventChannel)\b|dart:ffi'),
    include: _seamRootsWithoutOcr,
  ),
  ConventionRule(
    id: 'SEAM-13',
    group: _seamsGroup,
    banned: 'Process and Process.run',
    alternative: 'none; ban',
    pattern: RegExp(r'\bProcess\b'),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'ASYNC-5',
    group: _asyncGroup,
    banned: 'sync file IO in lib',
    alternative: 'use the async variants',
    pattern: RegExp(
      r'\b(readAs(String|Bytes|Lines)|writeAs(String|Bytes)|exists|create|'
      r'delete|rename|copy|length|stat|open|list|lastModified|lastAccessed|'
      r'setLastModified|setLastAccessed|resolveSymbolicLinks)Sync\(|'
      r'\bProcess\.(run|start)Sync\b',
    ),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'ASYNC-6',
    group: _asyncGroup,
    banned: 'sleep() and Isolate.spawn',
    alternative:
        'use Future.delayed through app/lib/boot/app_timer.dart, and '
        'runInIsolate from app/lib/boot/compute_runner.dart',
    pattern: RegExp(r'(?<![.\w])sleep\(|\bIsolate\.spawn\b'),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'ASYNC-7',
    group: _asyncGroup,
    banned: 'Future.then chain',
    alternative: 'use async and await',
    pattern: RegExp(r'\.then\('),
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
    exclude: _boundarySeams,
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
    pattern: RegExp(
      r'\b(first|last|single)Where\b[^;]*\borElse\b|^\s*orElse\s*:',
    ),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-7',
    group: _typesGroup,
    banned: 'cast<T>()',
    alternative: 'use whereType<T>()',
    pattern: RegExp(r'\.cast\s*[<(]'),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-10',
    group: _typesGroup,
    banned: 'HashMap and HashSet',
    alternative: 'use LinkedHashMap or Map for deterministic order',
    pattern: RegExp(r'\bHash(Map|Set)\b'),
    include: _seamRoots,
  ),
  ConventionRule(
    id: 'TYPE-17',
    group: _typesGroup,
    banned: 'hand-written == and hashCode in app and analysis code',
    alternative: 'use Equatable; domain keeps hand-written equality',
    pattern: RegExp(r'\boperator\s*==|\bint\s+get\s+hashCode\b'),
    include: _appAndAnalysisLibRoots,
  ),
];

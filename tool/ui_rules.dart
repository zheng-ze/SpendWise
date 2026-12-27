import 'convention_rule.dart';
import 'i18n_lines.dart';
import 'source_roots.dart';
import 'text_literal_lines.dart';

const _widgetsGroup = 'widgets';
const _lifecycleGroup = 'lifecycle';
const _riverpodGroup = 'riverpod';
const _navigationGroup = 'navigation';
const _i18nGroup = 'i18n-a11y';

final uiConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'WIDG-2',
    group: _widgetsGroup,
    banned: 'IntrinsicHeight and IntrinsicWidth',
    alternative: 'use explicit sizes or a Table or Row with crossAxisAlignment',
    pattern: RegExp(r'(?<!\w)Intrinsic(Height|Width)\b'),
    include: uiRoots,
  ),
  ConventionRule(
    id: 'WIDG-3',
    group: _widgetsGroup,
    banned: 'shrinkWrap: true',
    alternative: 'use a bounded list or slivers',
    pattern: RegExp(r'\bshrinkWrap:\s*true\b'),
    include: uiRoots,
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
    include: uiRoots,
  ),
  ConventionRule(
    id: 'LIFE-10',
    group: _lifecycleGroup,
    banned: 'MediaQuery.of(context) and MediaQuery.maybeOf(context)',
    alternative:
        'use MediaQuery.sizeOf, viewInsetsOf or paddingOf, which rebuild only when that one property changes',
    pattern: RegExp(r'\bMediaQuery\.(maybeOf|of)\('),
    include: uiRoots,
  ),
  ConventionRule(
    id: 'RIVER-2',
    group: _riverpodGroup,
    banned: 'StateProvider and StateNotifierProvider',
    alternative: 'use NotifierProvider',
    pattern: RegExp(r'\b(StateProvider|StateNotifierProvider)\b'),
    include: appLibRoots,
  ),
  ConventionRule(
    id: 'RIVER-3',
    group: _riverpodGroup,
    banned: 'ChangeNotifierProvider',
    alternative: 'use NotifierProvider',
    pattern: RegExp(r'\bChangeNotifierProvider\b'),
    include: appLibRoots,
  ),
  ConventionRule(
    id: 'RIVER-8',
    group: _riverpodGroup,
    banned: 'ProviderContainer in lib',
    alternative: 'use the provider scope through WidgetRef or Ref',
    pattern: RegExp(r'\bProviderContainer\b'),
    include: appLibRoots,
  ),
  ConventionRule(
    id: 'NAV-5',
    group: _navigationGroup,
    banned:
        'showDialog, showModalBottomSheet, showCupertinoDialog, showCupertinoModalPopup, showBottomSheet, showGeneralDialog, showCupertinoSheet and showAdaptiveDialog',
    alternative: 'use AppSheet or the destructive confirmation helper',
    pattern: RegExp(
      r'\b(showDialog|showModalBottomSheet|showCupertinoDialog|showCupertinoModalPopup|showBottomSheet|showGeneralDialog|'
      r'showCupertinoSheet|showAdaptiveDialog)\b',
    ),
    include: uiRoots,
    exclude: sheetSeam,
  ),
  ConventionRule(
    id: 'NAV-6',
    group: _navigationGroup,
    banned: 'WillPopScope',
    alternative: 'use PopScope',
    pattern: RegExp(r'\bWillPopScope\b'),
    include: uiRoots,
  ),
  const ConventionRule(
    id: 'I18N-1',
    group: _i18nGroup,
    banned:
        'EdgeInsets.only(left/right), EdgeInsets.fromLTRB, Alignment left and right constants, TextAlign.left/right and Positioned(left/right)',
    alternative:
        'use EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start/end and PositionedDirectional',
    lineFinder: directionalLineNumbers,
    include: uiRoots,
  ),
  ConventionRule(
    id: 'I18N-2',
    group: _i18nGroup,
    banned: 'hardcoded TextDirection.ltr',
    alternative: 'use the ambient Directionality',
    pattern: RegExp(r'\bTextDirection\.ltr\b'),
    include: uiRoots,
  ),
  ConventionRule(
    id: 'I18N-9',
    group: _i18nGroup,
    banned: 'ExcludeSemantics',
    alternative: 'label the widget instead',
    pattern: RegExp(r'\bExcludeSemantics\b'),
    include: uiRoots,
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
    include: uiRoots,
    exclude: themeSeam,
  ),
  const ConventionRule(
    id: 'I18N-3',
    group: _i18nGroup,
    banned: 'hardcoded user-visible Text string literal',
    alternative:
        'use a named constant beside the widget that uses it, in '
        'app/lib/ui/common/ only when shared code uses it',
    lineFinder: textLiteralLineNumbers,
    include: uiRoots,
  ),
  ConventionRule(
    id: 'I18N-4',
    group: _i18nGroup,
    banned: 'toUpperCase and toLowerCase for display',
    alternative: 'use a locale-aware helper in app/lib/ui/format/',
    pattern: RegExp(r'\.(toUpperCase|toLowerCase)\('),
    include: uiRoots,
    exclude: formatSeam,
  ),
  ConventionRule(
    id: 'I18N-12',
    group: _i18nGroup,
    banned: 'Color(0x...) literal outside app/lib/ui/theme/',
    alternative: 'use a SpendwiseColors token',
    pattern: RegExp(r'\bColor\(\s*0x'),
    include: uiRoots,
    exclude: themeSeam,
  ),
];

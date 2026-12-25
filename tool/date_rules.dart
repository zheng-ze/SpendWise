import 'convention_rule.dart';
import 'line_matches.dart';
import 'source_roots.dart';

const _datesGroup = 'dates';
const _callArguments = r'(?:[^()]|\([^()]*\))*?';
const _nestingDepth = 3;
String _balancedArguments() {
  var found = _callArguments;
  for (var depth = 0; depth < _nestingDepth; depth++) {
    found = '(?:[^()]|${r'\('}$found${r'\)'})*?';
  }
  return found;
}

final _localDateTimePattern = RegExp(
  r'(?<![\w.])DateTime\(|\bDateTime\.from(?:Milli|Micro)secondsSinceEpoch\('
  '(?!${_balancedArguments()}'
  r'\bisUtc:\s*true\b)',
);

final dateConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'DATE-1',
    group: _datesGroup,
    banned: '.toUtc()',
    alternative: 'use startOfDayUtc',
    pattern: RegExp(r'\.toUtc\(\)'),
    include: allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-2',
    group: _datesGroup,
    banned: '.toLocal()',
    alternative:
        'use startOfDayUtc and display-layer formatting in app/lib/ui/format/date_format.dart',
    pattern: RegExp(r'\.toLocal\(\)'),
    include: allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-3',
    group: _datesGroup,
    banned:
        'local DateTime(...) constructor, and fromMillisecondsSinceEpoch or '
        'fromMicrosecondsSinceEpoch without isUtc: true',
    alternative:
        'use DateTime.utc(...) or startOfDayUtc, and the injected clock',
    lineFinder: (lines) => regexLineNumbers(lines, _localDateTimePattern),
    include: allSourceRoots,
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
    include: allSourceRoots,
  ),
  ConventionRule(
    id: 'DATE-5',
    group: _datesGroup,
    banned: 'DateTime.now() and DateTime.timestamp() outside the boot clock',
    alternative: 'use an injected clock',
    pattern: RegExp(r'\bDateTime\.(now|timestamp)\b'),
    include: allSourceRoots,
    seamPatterns: {
      clockSeam: RegExp(r'DateTime\.now\(\)\.(milli|micro)secondsSinceEpoch'),
    },
  ),
];

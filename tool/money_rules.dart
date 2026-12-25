import 'convention_rule.dart';
import 'source_roots.dart';

const _moneyGroup = 'money';
const _enumsGroup = 'enums';

final moneyConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'MONEY-1',
    group: _moneyGroup,
    banned: 'double in domain and analysis code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bdouble\b'),
    include: domainAndAnalysisCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-2',
    group: _moneyGroup,
    banned: 'num in lib code',
    alternative: 'use Decimal',
    pattern: RegExp(r'\bnum\b'),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-4',
    group: _moneyGroup,
    banned: 'toStringAsFixed outside app/lib/ui/format/',
    alternative: 'use the formatting helpers in money_format.dart',
    pattern: RegExp(r'\.toStringAsFixed\('),
    include: allCodeRoots,
    exclude: formatSeam,
  ),
  ConventionRule(
    id: 'MONEY-8',
    group: _moneyGroup,
    banned: 'int.parse, double.parse and num.parse',
    alternative: 'use tryParse, and Decimal.tryParse for money',
    pattern: RegExp(r'\b(int|double|num)\.parse\('),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-9',
    group: _moneyGroup,
    banned:
        'double.tryParse(controller.text) and decimal-point FilteringTextInputFormatter regexes for amounts',
    alternative: 'use app/lib/ui/format/amount_parse.dart',
    pattern: RegExp(
      r'double\.tryParse\([^)]*\.text\)|FilteringTextInputFormatter\.allow\([^)]*\\\.',
    ),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'MONEY-12',
    group: _moneyGroup,
    banned: 'currency-symbol string literal',
    alternative: 'use money_format.dart',
    pattern: RegExp(r'[€£¥]|\bS\$(?![\w{])'),
    include: allCodeRoots,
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
    include: allSourceRoots,
  ),
];

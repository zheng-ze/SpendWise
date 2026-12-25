import 'convention_rule.dart';
import 'line_matches.dart';
import 'source_lines.dart';
import 'source_roots.dart';

const _securityGroup = 'security';
const _stringsGroup = 'strings';
const _secretNames = 'token|password|secret|apikey|credential';
const _descriptiveSuffixes = 'type|name|label|title|hint|field|header';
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
  r'(?:\bdeveloper\.log|logger(?:\w*\))?\s*\.\w+)'
  '\\(${_withinCall(_secretNamesWithPii)}',
  caseSensitive: false,
);
final _builtUriPattern = RegExp(
  r'Uri\.(?:parse|tryParse)\(' + _withinCall(r'\+|\$'),
);
final _hardcodedSecretPattern = RegExp(
  '($_secretNames|passwd|privatekey)'
  '${r'(?!\w*?(?:'}$_descriptiveSuffixes)${r's?(?!\w))'}'
  r"""\w*['"]?\s*[:=]\s*r?['"][^'"]{4,}['"]|['"]https://""",
  caseSensitive: false,
);

final securityConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'SEC-2',
    group: _securityGroup,
    banned: 'md5 and sha1',
    alternative: 'use a current hash such as sha256',
    pattern: RegExp(r'\b(md5|sha1)\b', caseSensitive: false),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-3',
    group: _securityGroup,
    banned: 'badCertificateCallback',
    alternative: 'use none; ban',
    pattern: RegExp(r'\bbadCertificateCallback\b'),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-4',
    group: _securityGroup,
    banned: 'plain http:// URL and Uri.http',
    alternative: 'use https://',
    pattern: RegExp(r"""['"]http://|\bUri\.http\("""),
    include: allCodeRoots,
    exclude: xmlNamespaceSeam,
  ),
  ConventionRule(
    id: 'SEC-5',
    group: _securityGroup,
    banned:
        'hardcoded keys, passwords, tokens and URLs outside app/lib/boot/app_config.dart',
    alternative: 'use --dart-define through one config seam',
    lineFinder: (lines) => regexLineNumbers(lines, _hardcodedSecretPattern),
    include: allLibRoots,
    exclude: configSeam,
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
    include: databaseSeam,
  ),
  ConventionRule(
    id: 'SEC-7',
    group: _securityGroup,
    banned: 'logging tokens, passwords, payloads or PII',
    alternative: 'log an error type only',
    lineFinder: (lines) => regexLineNumbers(lines, _loggedSecretPattern),
    include: allLibRoots,
  ),
  ConventionRule(
    id: 'SEC-8',
    group: _securityGroup,
    banned: 'string-concatenated or interpolated Uri.parse and Uri.tryParse',
    alternative: 'use Uri(...) or Uri.https',
    lineFinder: (lines) => regexLineNumbers(lines, _builtUriPattern),
    include: allCodeRoots,
  ),
  ConventionRule(
    id: 'SEC-10',
    group: _securityGroup,
    banned: 'WebView with unrestricted JavaScript',
    alternative: 'restrict it',
    pattern: RegExp(
      r'Java[sS]criptMode\.unrestricted|javaScriptEnabled\s*:\s*true',
    ),
    include: allCodeRoots,
  ),
  const ConventionRule(
    id: 'STR-2',
    group: _stringsGroup,
    banned: 'RegExp( outside a top-level final',
    alternative: 'use a top-level final',
    lineFinder: inlineRegExpLines,
    include: allLibRoots,
  ),
];

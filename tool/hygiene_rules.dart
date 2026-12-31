import 'dart:convert';

import 'findings.dart';
import 'git_changed.dart';
import 'git_rules.dart';
import 'repo_files.dart';

const _ignoredRule = RepoRule(
  id: 'HYG-1',
  group: hygieneGroup,
  banned: 'a tracked file that .gitignore matches',
  alternative: 'untrack it and keep it ignored in .gitignore',
);
const dependencyRegistryRule = RepoRule(
  id: 'HYG-6',
  group: hygieneGroup,
  banned: 'an unrecorded, stale or non-permissive dependency',
  alternative:
      'keep one complete row per hosted dependency in docs/DEPENDENCIES.md '
      'with a permissive licence',
);

const _secretRule = RepoRule(
  id: 'HYG-7',
  group: hygieneGroup,
  banned: 'a committed signing key, keystore or .env file',
  alternative: 'keep it outside git; commit a .env.example for the key names',
);
const _sizeRule = RepoRule(
  id: 'HYG-9',
  group: hygieneGroup,
  banned: 'a tracked file over 500 KB',
  alternative: 'shrink it or keep it outside git',
);
const _conflictRule = RepoRule(
  id: 'HYG-10',
  group: hygieneGroup,
  banned: 'a merge conflict marker',
  alternative: 'resolve the conflict',
);
const _whitespaceRule = RepoRule(
  id: 'HYG-11',
  group: hygieneGroup,
  banned: 'CR line endings, trailing whitespace or a missing final newline',
  alternative: 'use LF, trim line ends and end the file with a newline',
);
const _pinRule = RepoRule(
  id: 'HYG-12',
  group: hygieneGroup,
  banned: 'a GitHub action or container image referenced by tag',
  alternative: 'pin a commit SHA with a version comment, or an image digest',
);
const _wrapperRule = RepoRule(
  id: 'HYG-13',
  group: hygieneGroup,
  banned: 'a Gradle wrapper without a distribution checksum',
  alternative: 'set distributionSha256Sum',
);
const _goldenRule = RepoRule(
  id: 'HYG-14',
  group: hygieneGroup,
  banned: 'a golden image or test screenshot',
  alternative:
      'keep test images only in packages/ocr/test/fixtures/ or docs/screenshots/',
);

const List<RepoRule> hygieneRules = [
  _ignoredRule,
  dependencyRegistryRule,
  _secretRule,
  _sizeRule,
  _conflictRule,
  _whitespaceRule,
  _pinRule,
  _wrapperRule,
  _goldenRule,
];

class CiRule extends RepoRule {
  const CiRule({
    required super.id,
    required super.group,
    required super.banned,
    required super.alternative,
    required this.workflow,
  });

  final String workflow;
}

const List<CiRule> ciRules = [
  CiRule(
    id: 'HYG-5',
    group: hygieneGroup,
    banned: 'a hand-edited or stale generated file',
    alternative: 'regenerate it with dart run build_runner build',
    workflow: '.github/workflows/quality.yml',
  ),
  CiRule(
    id: 'HYG-8',
    group: hygieneGroup,
    banned: 'a secret anywhere in the git history',
    alternative: 'rotate the secret, then remove it',
    workflow: '.github/workflows/security.yml',
  ),
  CiRule(
    id: 'HYG-15',
    group: hygieneGroup,
    banned:
        'a workflow or shell script that fails actionlint, shellcheck or '
        'zizmor',
    alternative: 'fix the finding the tool prints',
    workflow: '.github/workflows/quality.yml',
  ),
];

const int _maxBytes = 500 * 1024;
const _oversizeAllowed = {'docs/design/Design.fig'};
const _workflowDirectory = '.github/';
const _wrapperName = 'gradle-wrapper.properties';
const _markdownExtension = '.md';
const _envExample = '.env.example';
const _localImage = 'Dockerfile';
const _ignoreFileName = '.gitignore';
const _expressionStart = r'$';

final _secretName = RegExp(
  r'(^|/)(key\.properties|\.env(\..*)?|[^/]*\.'
  r'(jks|keystore|p12|pfx|pem|key|p8|mobileprovision))$',
  caseSensitive: false,
);
final _goldenImage = RegExp(
  r'(^|/)goldens/|(^|/)test/.*\.(png|jpe?g)$',
  caseSensitive: false,
);
final _allowedImage = RegExp(
  '(^|/)(packages/ocr/test/fixtures|docs/screenshots)/',
  caseSensitive: false,
);
final _conflictMarker = RegExp(r'^(<{7}|>{7}|\|{7})( |\r?$)');
final _trailingSpace = RegExp(r'[ \t]\r?$');
final _yamlFile = RegExp(r'\.ya?ml$');
final _yamlComment = RegExp(r'(^|\s)#.*$');
final _yamlQuote = RegExp('["\']');
final _actionUse = RegExp(r'(?:^\s*(?:-\s+)?|[{,]\s*)uses:\s*([^\s,}]+)');
final _pinnedAction = RegExp(r'@[0-9a-f]{40}$');
final _imageKey = RegExp(
  r'(?:^\s*(?:-\s+)?|[{,]\s*)(?:image|container):\s*([^\s,{}]+)',
);
final _registryImage = RegExp(
  r'(?:docker://|(?:ghcr|docker|gcr|quay)\.io/|public\.ecr\.aws/'
  r'|mcr\.microsoft\.com/)\S+',
);
final _versionComment = RegExp(r'#\s*v?\d');
final _checksum = RegExp(r'^distributionSha256Sum=[0-9a-f]{64}\s*$');
const _digest = '@sha256:';

List<Finding> hygieneFindings({
  required Set<String>? selected,
  required RepoFiles files,
  String? group,
}) {
  if (group != null && group != hygieneGroup) return const [];
  final paths = (selected?.toList() ?? trackedFiles())..sort();
  final ignored = trackedIgnoredFiles().toSet();
  final flagged = paths.any(_isIgnoreFile)
      ? ignored
      : ignored.intersection(paths.toSet());
  return [
    for (final path in flagged) _ignoredRule.at(path, 1),
    for (final path in paths)
      if (files.bytes(path) case final bytes?) ..._fileFindings(path, bytes),
  ];
}

bool _isIgnoreFile(String path) => path.split('/').last == _ignoreFileName;

bool _isForbiddenImage(String path) =>
    _goldenImage.hasMatch(path) && !_allowedImage.hasMatch(path);

List<Finding> _fileFindings(String path, List<int> bytes) {
  final findings = [
    if (_secretName.hasMatch(path) && !path.endsWith(_envExample))
      _secretRule.at(path, 1),
    if (bytes.length > _maxBytes && !_oversizeAllowed.contains(path))
      _sizeRule.at(path, 1),
    if (_isForbiddenImage(path)) _goldenRule.at(path, 1),
  ];
  if (bytes.isEmpty || bytes.contains(0)) return findings;
  final text = utf8.decode(bytes, allowMalformed: true);
  final lines = text.split('\n');
  return [
    ...findings,
    ..._matching(_conflictRule, path, lines, _conflictMarker.hasMatch),
    ..._whitespaceFindings(path, text, lines),
    if (path.startsWith(_workflowDirectory) && _yamlFile.hasMatch(path))
      ..._matching(_pinRule, path, lines, _isUnpinned),
    if (path.endsWith(_wrapperName) && !lines.any(_checksum.hasMatch))
      _wrapperRule.at(path, 1),
  ];
}

List<Finding> _matching(
  RepoRule rule,
  String path,
  List<String> lines,
  bool Function(String line) isViolation,
) => [
  for (var i = 0; i < lines.length; i++)
    if (isViolation(lines[i])) rule.at(path, i + 1),
];

List<Finding> _whitespaceFindings(
  String path,
  String text,
  List<String> lines,
) {
  if (path.startsWith(releasedSnapshots)) return const [];
  final carriage = lines.indexWhere((line) => line.endsWith('\r'));
  final trimmed = !path.endsWith(_markdownExtension);
  return [
    if (carriage >= 0) _whitespaceRule.at(path, carriage + 1),
    if (trimmed)
      ..._matching(_whitespaceRule, path, lines, _trailingSpace.hasMatch),
    if (!text.endsWith('\n')) _whitespaceRule.at(path, lines.length),
  ];
}

bool _isUnpinned(String line) {
  final comment = _yamlComment.firstMatch(line)?.group(0) ?? '';
  final code = line
      .substring(0, line.length - comment.length)
      .replaceAll(_yamlQuote, '');
  final action = _actionUse.firstMatch(code)?.group(1);
  if (action != null) return _isUnpinnedAction(action, comment);
  final image =
      _imageKey.firstMatch(code)?.group(1) ??
      _registryImage.firstMatch(code)?.group(0);
  return image != null && !_isFixedImage(image);
}

bool _isFixedImage(String image) =>
    image.contains(_digest) ||
    image.startsWith(_expressionStart) ||
    image.endsWith(_localImage);

bool _isUnpinnedAction(String target, String comment) {
  if (target.startsWith('./')) return false;
  if (target.startsWith('docker://')) return !target.contains(_digest);
  return !_pinnedAction.hasMatch(target) || !_versionComment.hasMatch(comment);
}

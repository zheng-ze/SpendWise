import 'dart:convert';

import 'findings.dart';
import 'repo_files.dart';

const _markerRule = RepoRule(
  id: 'HYG-16',
  group: hygieneGroup,
  banned: 'a knowledge entry without a Last reconciled marker',
  alternative:
      'add "Last reconciled: <yyyy-mm-dd or commit SHA>" on its own line',
);
const _greptileRule = RepoRule(
  id: 'HYG-17',
  group: hygieneGroup,
  banned: 'a Greptile file list that differs from the knowledge entries',
  alternative:
      'list exactly the files of docs/knowledge/ in .greptile/files.md',
);
const _indexRule = RepoRule(
  id: 'HYG-18',
  group: hygieneGroup,
  banned: 'a knowledge entry that the index does not name',
  alternative: 'link it in docs/knowledge/INDEX.md',
);

const List<RepoRule> knowledgeRules = [_markerRule, _greptileRule, _indexRule];

const _knowledgeDirectory = 'docs/knowledge';
const _knowledgePrefix = '$_knowledgeDirectory/';
const _indexPath = '${_knowledgePrefix}INDEX.md';
const _greptileFiles = '.greptile/files.md';
const _markdownExtension = '.md';
const _markerStart = 'Last reconciled:';

final _marker = RegExp(
  r'^Last reconciled: (\d{4}-\d{2}-\d{2}|[0-9a-f]{7,40})$',
  multiLine: true,
);
final _greptilePath = RegExp(r'"path":\s*"([^"]+)"');

List<Finding> knowledgeFindings({
  required Set<String>? selected,
  required RepoFiles files,
  String? group,
}) {
  if (group != null && group != hygieneGroup) return const [];
  if (selected != null && !selected.any(_isKnowledgeInput)) return const [];
  final entries = files.under(_knowledgeDirectory).where(_isEntry).toList()
    ..sort();
  return [
    ..._markerFindings(entries, files),
    ..._greptileFindings(entries, files),
    ..._indexFindings(entries, files),
  ];
}

bool _isKnowledgeInput(String path) =>
    path == _greptileFiles || path.startsWith(_knowledgePrefix);

bool _isEntry(String path) =>
    path.endsWith(_markdownExtension) &&
    !path.substring(_knowledgePrefix.length).contains('/');

List<Finding> _markerFindings(List<String> entries, RepoFiles files) => [
  for (final path in entries)
    if (files.read(path) case final text? when !_marker.hasMatch(text))
      _markerRule.at(path, _markerLine(text)),
];

int _markerLine(String text) {
  final lines = const LineSplitter().convert(text);
  final malformed = lines.indexWhere((line) => line.startsWith(_markerStart));
  return malformed < 0 ? 1 : malformed + 1;
}

List<Finding> _greptileFindings(List<String> entries, RepoFiles files) {
  final text = files.read(_greptileFiles) ?? '';
  final listed = {
    for (final match in _greptilePath.allMatches(text))
      if (match.group(1)!.startsWith(_knowledgePrefix))
        match.group(1)!: _lineAt(text, match.end),
  };
  return [
    for (final path in entries)
      if (!listed.containsKey(path))
        _missing(_greptileRule, _greptileFiles, path),
    for (final MapEntry(key: path, value: line) in listed.entries)
      if (!entries.contains(path)) _greptileRule.at(_greptileFiles, line),
  ];
}

int _lineAt(String text, int offset) =>
    '\n'.allMatches(text.substring(0, offset)).length + 1;

List<Finding> _indexFindings(List<String> entries, RepoFiles files) {
  final index = files.read(_indexPath) ?? '';
  return [
    for (final path in entries)
      if (path != _indexPath && !index.contains(_baseName(path)))
        _missing(_indexRule, _indexPath, _baseName(path)),
  ];
}

String _baseName(String path) => path.substring(_knowledgePrefix.length);

Finding _missing(RepoRule rule, String path, String entry) => Finding(
  id: rule.id,
  banned: rule.banned,
  alternative: '${rule.alternative} (missing $entry)',
  path: path,
  line: 1,
);

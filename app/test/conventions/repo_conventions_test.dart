import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/settings/display_preferences.dart';

const _knowledgeDirectory = '../docs/knowledge';
const _greptileFiles = '../.greptile/files.md';
const _indexFile = 'INDEX.md';
const _markdownExtension = '.md';
const _greptilePathPrefix = 'docs/knowledge/';

/// Overview cards that are deliberately absent from the default list. Remove an entry when the card
/// joins the defaults.
const _notInDefaults = {OverviewWidgetKind.topCategories};

final _marker = RegExp(
  r'^Last reconciled: (\d{4}-\d{2}-\d{2}|[0-9a-f]{7,40})$',
  multiLine: true,
);
final _greptilePath = RegExp(r'"path":\s*"([^"]+)"');

List<File> _knowledgeEntries() =>
    Directory(_knowledgeDirectory)
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith(_markdownExtension))
        .toList();

String _baseName(File file) => file.uri.pathSegments.last;

void main() {
  group('repo conventions', () {
    test('every Overview card is in the default list', () {
      final defaults = DisplayPreferences().overviewWidgets.toSet();
      final missing = OverviewWidgetKind.values
          .where((kind) => !defaults.contains(kind))
          .toSet();
      expect(missing, _notInDefaults);
    });

    test('every knowledge entry carries a Last reconciled marker', () {
      final unmarked = _knowledgeEntries()
          .where((file) => !_marker.hasMatch(file.readAsStringSync()))
          .map(_baseName);
      expect(unmarked, isEmpty);
    });

    test('the Greptile file list matches the knowledge entries', () {
      final listed = _greptilePath
          .allMatches(File(_greptileFiles).readAsStringSync())
          .map((match) => match.group(1)!)
          .where((path) => path.startsWith(_greptilePathPrefix))
          .toSet();
      final actual = _knowledgeEntries()
          .map((file) => '$_greptilePathPrefix${_baseName(file)}')
          .toSet();
      expect(listed, actual);
    });

    test('the knowledge index names every entry', () {
      final index = File('$_knowledgeDirectory/$_indexFile').readAsStringSync();
      final unnamed = _knowledgeEntries()
          .map(_baseName)
          .where((name) => name != _indexFile && !index.contains(name));
      expect(unnamed, isEmpty);
    });
  });
}

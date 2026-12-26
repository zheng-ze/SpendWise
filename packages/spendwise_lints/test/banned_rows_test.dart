import 'dart:io';

import 'package:spendwise_lints/main.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:test/test.dart';

const _trackerFile = '../../docs/BANNED.md';
const _separator = '|';
const _pluginMechanism = 'plugin';
const _idCell = 1;
const _bannedCell = 2;
const _alternativeCell = 3;
const _mechanismCell = 4;

Map<String, (String, String)> _pluginRows() {
  final cells = File(_trackerFile)
      .readAsLinesSync()
      .where((line) => line.startsWith(_separator))
      .map((line) => line.split(_separator).map((c) => c.trim()).toList())
      .where((cells) => cells.length > _mechanismCell)
      .where((cells) => cells[_mechanismCell] == _pluginMechanism);
  return {
    for (final row in cells)
      row[_idCell]: (row[_bannedCell], row[_alternativeCell]),
  };
}

Map<String, (String, String)> _ruleTexts() => {
  for (final rule in spendwiseRules.whereType<BannedRule>())
    rule.ruleCode: (rule.banned, rule.alternative),
};

void main() {
  test('every plugin row matches the text its rule reports', () {
    final texts = _ruleTexts();

    expect(texts, hasLength(spendwiseRules.length));
    expect(_pluginRows(), texts);
  });
}

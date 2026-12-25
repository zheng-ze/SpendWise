import 'dart:io';

import 'package:spendwise_lints/main.dart';
import 'package:test/test.dart';

const _rulesDirectory = 'lib/src/rules';
final _declaredId = RegExp(r"LintCode\(\s*'([a-z0-9_]+)'");

List<String> _declaredIds() => [
  for (final file in Directory(_rulesDirectory).listSync().whereType<File>())
    for (final match in _declaredId.allMatches(file.readAsStringSync()))
      ?match.group(1),
];

List<String> _registeredIds() => [
  for (final rule in spendwiseRules)
    for (final code in rule.diagnosticCodes) code.lowerCaseName,
];

void main() {
  test('every declared rule is registered and no other', () {
    final declared = _declaredIds();

    expect(declared, isNotEmpty);
    expect(_registeredIds(), unorderedEquals(declared));
  });
}

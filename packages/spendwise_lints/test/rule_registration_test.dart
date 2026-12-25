import 'dart:io';

import 'package:spendwise_lints/main.dart';
import 'package:test/test.dart';

const _rulesDirectory = 'lib/src/rules';
const _helperSuffix = '_support.dart';
final _declaredId = RegExp(r"super\(\s*'([A-Z0-9]+-\d+)'");

String _declaredName(File file) {
  final id = _declaredId.firstMatch(file.readAsStringSync())?.group(1);
  return id?.toLowerCase().replaceAll('-', '_') ?? file.path;
}

List<String> _declaredNames() => [
  for (final file in Directory(_rulesDirectory).listSync().whereType<File>())
    if (!file.path.endsWith(_helperSuffix)) _declaredName(file),
];

List<String> _registeredNames() => [
  for (final rule in spendwiseRules)
    for (final code in rule.diagnosticCodes) code.lowerCaseName,
];

void main() {
  test('every declared rule is registered and no other', () {
    final declared = _declaredNames();

    expect(declared, isNotEmpty);
    expect(_registeredNames(), unorderedEquals(declared));
  });
}

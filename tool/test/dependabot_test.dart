import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _configPath = '../.github/dependabot.yml';
const _packageList = 'packages.txt';

Set<String> _listedPackages() => {
  for (final line in File(_packageList).readAsLinesSync())
    if (line.isNotEmpty && !line.startsWith('#')) '/${line.split(' ').first}',
};

Set<String> _pubDirectories() {
  final config = loadYaml(File(_configPath).readAsStringSync()) as YamlMap;
  final updates = (config['updates'] as YamlList).cast<YamlMap>();
  final pub = updates.firstWhere(
    (update) => update['package-ecosystem'] == 'pub',
  );
  return {...(pub['directories'] as YamlList).cast<String>()};
}

void main() {
  test('dependabot watches every package in packages.txt', () {
    expect(_pubDirectories(), _listedPackages());
  });
}

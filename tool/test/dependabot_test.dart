import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const _configPath = '../.github/dependabot.yml';
const _rootPubspec = '../pubspec.yaml';
const _appPubspec = '../app/pubspec.yaml';

Set<String> _pubDirectories() {
  final config = loadYaml(File(_configPath).readAsStringSync()) as YamlMap;
  final updates = (config['updates'] as YamlList).cast<YamlMap>();
  final pub = updates.firstWhere(
    (update) => update['package-ecosystem'] == 'pub',
  );
  return {...(pub['directories'] as YamlList).cast<String>()};
}

Object? _flutterPin(String path) {
  final pubspec = loadYaml(File(path).readAsStringSync()) as YamlMap;
  return (pubspec['environment'] as YamlMap)['flutter'];
}

void main() {
  test('dependabot watches the workspace root', () {
    expect(_pubDirectories(), {'/'});
  });

  test('the root pins the Flutter that the app pins, for dependabot', () {
    expect(_flutterPin(_rootPubspec), isNotNull);
    expect(_flutterPin(_rootPubspec), _flutterPin(_appPubspec));
  });
}

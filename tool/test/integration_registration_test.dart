import 'dart:io';

import 'package:test/test.dart';

const _root = '../app/integration_test';
const _suffix = '_flows.dart';

String _source(String path) => File('$_root/$path').readAsStringSync();

void main() {
  final flowFiles = Directory('$_root/flows')
      .listSync()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith(_suffix));
  final targets = Directory(
    '$_root/targets',
  ).listSync().whereType<File>().map((file) => file.readAsStringSync()).join();

  test('every flow group runs in the full suite and has a target', () {
    final all = _source('app_test.dart');

    expect(flowFiles, isNotEmpty);
    for (final name in flowFiles) {
      expect(all, contains("'flows/$name'"), reason: name);
      expect(targets, contains("'../flows/$name'"), reason: name);
    }
  });
}

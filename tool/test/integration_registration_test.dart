import 'dart:io';

import 'package:test/test.dart';

import '../flow_shards.dart';

const _root = '../app/integration_test';
const _suffix = '_flows.dart';

String _source(String path) => File('$_root/$path').readAsStringSync();

void main() {
  final flowFiles = Directory('$_root/flows')
      .listSync()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith(_suffix))
      .toList();

  test('every flow file is a flow group', () {
    final grouped = flowGroups.values.map((group) => group.file);

    expect(flowFiles, isNotEmpty);
    expect(grouped, unorderedEquals(flowFiles));
  });

  test('the full suite imports and calls every flow group', () {
    final all = _source('app_test.dart');

    for (final FlowGroup(:file, :function) in flowGroups.values) {
      expect(all, contains("'flows/$file'"), reason: file);
      expect(all, contains('  $function();'), reason: function);
    }
  });

  test('every flow group function is declared in its file', () {
    for (final FlowGroup(:file, :function) in flowGroups.values) {
      final flows = _source('flows/$file');

      expect(flows, contains('void $function() {'), reason: file);
    }
  });
}

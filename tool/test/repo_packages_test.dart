import 'dart:io';

import 'package:test/test.dart';

import '../repo_packages.dart';

Directory _temporary(String name) {
  final directory = Directory.systemTemp.createTempSync(name);
  addTearDown(() => directory.deleteSync(recursive: true));
  return directory;
}

void main() {
  test('walkFiles does not follow links out of the tree', () {
    final outside = _temporary('walk_outside');
    File('${outside.path}/plugin.dart').createSync();
    final inside = _temporary('walk_inside');
    File('${inside.path}/own.dart').createSync();
    Link('${inside.path}/.symlinks').createSync(outside.path);
    Link(
      '${inside.path}/linked.dart',
    ).createSync('${outside.path}/plugin.dart');

    expect(walkFiles(inside), ['${inside.path}/own.dart']);
  });
}

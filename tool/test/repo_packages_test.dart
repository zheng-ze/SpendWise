import 'dart:io';

import 'package:test/test.dart';

import '../repo_packages.dart';

import 'support/temp_repo.dart';

void main() {
  test('walkFiles does not follow links out of the tree', () {
    final outside = temporaryDirectory('walk_outside');
    File('${outside.path}/plugin.dart').createSync();
    final inside = temporaryDirectory('walk_inside');
    File('${inside.path}/own.dart').createSync();
    Link('${inside.path}/.symlinks').createSync(outside.path);
    Link(
      '${inside.path}/linked.dart',
    ).createSync('${outside.path}/plugin.dart');

    expect(walkFiles(inside), ['${inside.path}/own.dart']);
  });
}

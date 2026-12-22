import 'dart:io';

import 'package:test/test.dart';

Future<String> compileConventions() async {
  final directory = Directory.systemTemp.createTempSync('conventions_kernel');
  addTearDown(() => directory.deleteSync(recursive: true));
  final output = '${directory.path}/conventions.dill';
  final result = await Process.run('dart', [
    'compile',
    'kernel',
    'conventions.dart',
    '-o',
    output,
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return output;
}

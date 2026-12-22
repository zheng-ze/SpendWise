import 'dart:io';

String compileConventions() {
  final directory = Directory.systemTemp.createTempSync('conventions_kernel');
  final output = '${directory.path}/conventions.dill';
  final result = Process.runSync('dart', [
    'compile',
    'kernel',
    'conventions.dart',
    '-o',
    output,
  ]);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  return output;
}

void deleteCompiled(String output) =>
    File(output).parent.deleteSync(recursive: true);

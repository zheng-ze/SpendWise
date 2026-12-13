import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dartExtension = '.dart';
const _generatedSuffix = '.g.dart';
const _selfPath = 'test/conventions/source_conventions_test.dart';
const _sourceRoots = ['lib', '../packages/domain/lib', '../packages/ocr/lib'];
const _testRoots = ['test', '../packages/domain/test', '../packages/ocr/test'];

final _widgetBuilderMethod = RegExp(r'^\s+Widget\s+_build\w*\(');
final _lintSuppression = RegExp(r'//\s*ignore(_for_file)?:');
final _plainHttp = RegExp(r"""['"]http://""");
final _wallClockRead = RegExp(r'DateTime\.now\(\)');
final _goldenAssertion = RegExp(r'matchesGoldenFile|goldenFileComparator');

List<File> _dartFiles(List<String> roots) {
  final files = <File>[];
  for (final root in roots) {
    final directory = Directory(root);
    if (!directory.existsSync()) continue;
    files.addAll(directory.listSync(recursive: true).whereType<File>());
  }
  return files.where((file) => file.path.endsWith(_dartExtension)).toList();
}

List<String> _violations(
  List<File> files,
  RegExp rule, {
  bool skipGenerated = true,
}) {
  final found = <String>[];
  for (final file in files) {
    if (file.path.endsWith(_selfPath)) continue;
    if (skipGenerated && file.path.endsWith(_generatedSuffix)) continue;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (rule.hasMatch(lines[i])) found.add('${file.path}:${i + 1}');
    }
  }
  return found;
}

void main() {
  group('source conventions', () {
    test('no Widget _buildX() methods inside classes', () {
      final files = _dartFiles(_sourceRoots);
      expect(_violations(files, _widgetBuilderMethod), isEmpty);
    });

    test('no lint suppressions outside generated code', () {
      final files = _dartFiles(_sourceRoots);
      expect(_violations(files, _lintSuppression), isEmpty);
    });

    test('lib reads the wall clock only in boot wiring', () {
      final files = _dartFiles(['lib'])
          .where((file) => !file.path.startsWith('lib/boot/'))
          .toList();
      expect(_violations(files, _wallClockRead), isEmpty);
    });

    test('no plain http:// URLs', () {
      final files = _dartFiles(_sourceRoots);
      expect(_violations(files, _plainHttp), isEmpty);
    });

    test('no golden tests during the UI revamp', () {
      final files = _dartFiles(_testRoots);
      expect(_violations(files, _goldenAssertion), isEmpty);
    });
  });
}

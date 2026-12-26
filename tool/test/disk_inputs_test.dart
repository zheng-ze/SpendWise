import 'dart:io';

import 'package:analyzer/dart/ast/ast.dart';
import 'package:test/test.dart';

import '../ci_plan.dart';
import '../integration_plan.dart';
import '../repo_files.dart';
import '../repo_packages.dart';
import '../test_ast.dart';

const _repositoryRoot = '..';
const _scannedPackages = [
  'app',
  'packages/domain',
  'packages/analysis',
  'packages/ocr',
];
const _outputKeys = {
  'app': 'app-shards',
  'packages/domain': 'domain-files',
  'packages/analysis': 'analysis-files',
  'packages/ocr': 'ocr-files',
};
const _dartSuffix = '.dart';
final Set<String> _platformNames = {
  for (final platform in FlowPlatform.values) platform.name,
};
const _interpolation = r'$';

final class _RepositoryFiles implements RepoFiles {
  const _RepositoryFiles();

  static const _disk = DiskFiles();
  static const _prefix = '$_repositoryRoot/';

  @override
  String? read(String path) => _disk.read('$_prefix$path');

  @override
  List<int>? bytes(String path) => _disk.bytes('$_prefix$path');

  @override
  Iterable<String> under(String root) => [
    for (final path in _disk.under('$_prefix$root'))
      path.substring(_prefix.length),
  ];
}

const RepoFiles _files = _RepositoryFiles();

typedef _DiskInput = ({String package, String testFile, String path});

String _beforeInterpolation(String text) => text.split(_interpolation).first;

String? _literalText(AstNode node) => switch (node) {
  SimpleStringLiteral(:final value) => _beforeInterpolation(value),
  StringInterpolation(:final elements) =>
    (elements.first as InterpolationString).value,
  _ => null,
};

Iterable<String> _literalsIn(String testFile) {
  final lines = _files.read(testFile)!.split('\n');
  return ParsedSource(lines).nodes.map(_literalText).nonNulls;
}

List<String> _filesAt(String path) {
  final type = FileSystemEntity.typeSync('$_repositoryRoot/$path');
  if (type == FileSystemEntityType.file) return [path];
  if (type != FileSystemEntityType.directory) return const [];
  return _files.under(path).toList();
}

bool _namesSomethingSpecific(String path, String package) =>
    path.isNotEmpty && !'$package/'.startsWith('$path/');

List<String> _diskFilesNamedBy(String literal, String package) {
  if (literal.isEmpty || literal.startsWith('/')) return const [];
  if (_platformNames.contains(literal.toLowerCase())) return const [];
  final path = normalizePath('$package/$literal');
  if (!_namesSomethingSpecific(path, package)) return const [];
  return [
    for (final file in _filesAt(path))
      if (!file.endsWith(_dartSuffix)) file,
  ];
}

List<_DiskInput> _diskInputs() => [
  for (final package in _scannedPackages)
    for (final testFile in _files.under('$package/test'))
      if (testFile.endsWith(_dartSuffix))
        for (final literal in _literalsIn(testFile))
          for (final path in _diskFilesNamedBy(literal, package))
            (package: package, testFile: testFile, path: path),
];

bool _selects(List<RepoPackage> packages, _DiskInput input) {
  final plan = planFor(
    changed: {input.path},
    packages: packages,
    files: _files,
  );
  final selected = plan.outputs(Workflow.quality)[_outputKeys[input.package]]!;
  return selected.contains(input.testFile.substring(input.package.length + 1));
}

void main() {
  final inputs = _diskInputs();

  test('finds the disk inputs the tests are known to read', () {
    final paths = {for (final input in inputs) input.path};

    expect(paths, contains('app/ios/Runner/Info.plist'));
    expect(paths, contains(startsWith('app/drift_schemas/')));
    expect(paths, contains(startsWith('packages/ocr/test/fixtures/')));
  });

  test('a change to any disk input runs the test that reads it', () {
    final packages = repoPackages(_files.read);

    final unmapped = {
      for (final input in inputs)
        if (!_selects(packages, input)) '${input.testFile} reads ${input.path}',
    };

    expect(unmapped, isEmpty);
  });
}

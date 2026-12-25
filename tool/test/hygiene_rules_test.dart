import 'dart:io';

import 'package:test/test.dart';

import '../findings.dart';

import 'support/compiled_cli.dart';

final String _cli = compileConventions();

const _pubspecPath = 'packages/domain/pubspec.yaml';
const _appPubspecPath = 'app/pubspec.yaml';
const _registryPath = 'docs/DEPENDENCIES.md';
const _workflowPath = '.github/workflows/ci.yml';
const _wrapperPath = 'app/android/gradle/wrapper/gradle-wrapper.properties';
const _header =
    '| Package | Purpose | Publisher | Licence |\n| --- | --- | --- | --- |\n';
const _decimalRow = '| decimal | money | example.dev | Apache-2.0 |\n';
const _pinnedSha = '3d3c42e5aac5ba805825da76410c181273ba90b1';
const _conflictStart = '<<<<<<<';
const int _oversize = 500 * 1024 + 1;

String _pubspec(String name, String dependencies) =>
    'name: $name\ndependencies:\n$dependencies';

Map<String, String> _cleanRepo() => {
  'tool/packages.txt': 'packages/domain dart\napp flutter\n',
  _pubspecPath: _pubspec('domain', '  decimal: ^3.2.7\n'),
  _appPubspecPath: _pubspec(
    'spendwise',
    '  domain:\n    path: ../packages/domain\n  flutter:\n    sdk: flutter\n',
  ),
  _registryPath: '$_header$_decimalRow',
  _workflowPath: 'steps:\n  - uses: actions/checkout@$_pinnedSha # v7.0.1\n',
  _wrapperPath: 'distributionSha256Sum=${'a' * 64}\n',
};

Future<void> _git(Directory repo, List<String> arguments) async {
  final result = await Process.run('git', [
    '-c',
    'user.name=t',
    '-c',
    'user.email=t@example.invalid',
    '-c',
    'commit.gpgsign=false',
    '-c',
    'core.hooksPath=/dev/null',
    ...arguments,
  ], workingDirectory: repo.path);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
}

void _write(Directory repo, Map<String, String> files) {
  for (final entry in files.entries) {
    final file = File('${repo.path}/${entry.key}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
  }
}

Future<Directory> _repo(Map<String, String> changes) async {
  final repo = Directory.systemTemp.createTempSync('hygiene');
  addTearDown(() => repo.deleteSync(recursive: true));
  _write(repo, {..._cleanRepo(), ...changes});
  await _git(repo, ['init', '-q']);
  await _git(repo, ['add', '-A', '-f']);
  return repo;
}

Future<String> _run(Directory repo, List<String> mode) async {
  final result = await Process.run('dart', [
    _cli,
    ...mode,
    '--group',
    hygieneGroup,
  ], workingDirectory: repo.path);
  return '${result.stderr}';
}

Future<String> _findings(Map<String, String> changes) async {
  final repo = await _repo(changes);
  final found = await _run(repo, ['--all']);
  return found;
}

void main() {
  tearDownAll(() => deleteCompiled(_cli));

  test('a clean repo reports nothing', () async {
    expect(await _findings({}), isEmpty);
  });

  test('HYG-1 reports a tracked file that .gitignore matches', () async {
    final found = await _findings({
      '.gitignore': '*.log\n',
      'app/flutter_01.log': 'crash\n',
    });

    expect(found, contains('app/flutter_01.log:1: [HYG-1]'));
    expect(found, contains('.gitignore'));
  });

  test('HYG-2 reports a version that is not a caret constraint', () async {
    for (final version in ['1.0.0', "'>=1.0.0 <2.0.0'", '']) {
      final found = await _findings({
        _pubspecPath: _pubspec('domain', '  decimal: $version\n'),
      });

      expect(found, contains('$_pubspecPath:3: [HYG-2]'), reason: version);
    }
  });

  test('HYG-2 leaves any and the pinned lint set to their rules', () async {
    final found = await _findings({
      _pubspecPath: _pubspec(
        'domain',
        '  decimal: any\n  very_good_analysis: 11.1.0\n',
      ),
      _registryPath:
          '$_header$_decimalRow| very_good_analysis | lints | a | MIT |\n',
    });

    expect(found, isEmpty);
  });

  test('HYG-3 reports a path outside the packages and a registry', () async {
    final found = await _findings({
      _pubspecPath: _pubspec(
        'domain',
        '  other:\n    path: ../../../other\n'
            '  decimal:\n    hosted: https://pub.example.invalid\n'
            '    version: ^1.0.0\n',
      ),
    });

    expect(found, contains('$_pubspecPath:3: [HYG-3]'));
    expect(found, contains('$_pubspecPath:5: [HYG-3]'));
  });

  test('HYG-6 reports a dependency without a row', () async {
    final found = await _findings({_registryPath: _header});

    expect(found, contains('$_pubspecPath:3: [HYG-6]'));
  });

  test('HYG-6 reports empty cells, stale rows and other licences', () async {
    for (final row in [
      '| decimal | | example.dev | Apache-2.0 |\n',
      '| decimal | money | example.dev | GPL-3.0 |\n',
      '$_decimalRow| gone | money | example.dev | MIT |\n',
    ]) {
      final found = await _findings({_registryPath: '$_header$row'});

      expect(found, contains('$_registryPath:'), reason: row);
      expect(found, contains('[HYG-6]'), reason: row);
    }
  });

  test('HYG-7 reports signing and secret files', () async {
    for (final path in [
      '.env',
      'app/.env.local',
      'app/key.properties',
      'a.p8',
    ]) {
      final found = await _findings({path: 'x\n'});

      expect(found, contains('$path:1: [HYG-7]'), reason: path);
    }
    expect(await _findings({'.env.example': 'x\n'}), isEmpty);
  });

  test('HYG-9 reports a file over the size limit', () async {
    final found = await _findings({'big.txt': '${'a' * _oversize}\n'});

    expect(found, contains('big.txt:1: [HYG-9]'));
  });

  test('HYG-10 reports a merge conflict marker', () async {
    final found = await _findings({'a.txt': 'x\n$_conflictStart HEAD\n'});

    expect(found, contains('a.txt:2: [HYG-10]'));
  });

  test('HYG-11 reports line endings and whitespace', () async {
    final found = await _findings({
      'crlf.txt': 'x\r\n',
      'ws.txt': 'x\ny \n',
      'end.txt': 'x',
    });

    expect(found, contains('crlf.txt:1: [HYG-11]'));
    expect(found, contains('ws.txt:2: [HYG-11]'));
    expect(found, contains('end.txt:1: [HYG-11]'));
  });

  test('HYG-11 allows Markdown breaks, binaries and snapshots', () async {
    final found = await _findings({
      'a.md': 'x  \n',
      'a.bin': 'x\x00 \r',
      'app/drift_schemas/v1.json': '{}',
    });

    expect(found, isEmpty);
  });

  test('HYG-12 reports unpinned actions and images', () async {
    final found = await _findings({
      _workflowPath:
          'steps:\n  - uses: actions/checkout@v7\n'
          '  - uses: actions/checkout@$_pinnedSha\n'
          '  - run: docker run ghcr.io/a/b:v1\n'
          '    image: postgres:16\n'
          '  - uses: ./.github/actions/local\n',
    });

    expect(found, contains('$_workflowPath:2: [HYG-12]'));
    expect(found, contains('$_workflowPath:3: [HYG-12]'));
    expect(found, contains('$_workflowPath:4: [HYG-12]'));
    expect(found, contains('$_workflowPath:5: [HYG-12]'));
    expect(found, isNot(contains('$_workflowPath:6:')));
  });

  test('HYG-13 reports a wrapper without a checksum', () async {
    final found = await _findings({_wrapperPath: 'distributionUrl=x\n'});

    expect(found, contains('$_wrapperPath:1: [HYG-13]'));
  });

  test('--staged and --base report only edited files', () async {
    final repo = await _repo({'old.txt': 'x '});
    await _git(repo, ['commit', '-qm', 'test: base']);
    _write(repo, {'new.txt': 'y '});
    await _git(repo, ['add', '-A']);

    final staged = await _run(repo, ['--staged']);
    await _git(repo, ['commit', '-qm', 'test: next']);
    final based = await _run(repo, ['--base', 'HEAD~1']);

    for (final found in [staged, based]) {
      expect(found, contains('new.txt:1: [HYG-11]'));
      expect(found, isNot(contains('old.txt')));
    }
  });

  test('HYG-6 reports a deleted registry in the edited pubspecs', () async {
    final repo = await _repo({});
    await _git(repo, ['commit', '-qm', 'test: base']);
    await _git(repo, ['rm', '-q', _registryPath]);

    final found = await _run(repo, ['--staged']);

    expect(found, contains('$_pubspecPath:3: [HYG-6]'));
  });

  test('HYG-7 covers every secret extension in any case', () async {
    final names = [
      for (final end in ['jks', 'keystore', 'p12', 'pfx', 'pem', 'key'])
        'a.$end',
      'a.p8',
      'a.mobileprovision',
      'b.JKS',
      'c.P12',
    ];
    final found = await _findings({for (final name in names) name: 'x\n'});

    for (final name in names) {
      expect(found, contains('$name:1: [HYG-7]'));
    }
  });

  test('HYG-9 allows a file at the limit and reports one byte more', () async {
    final found = await _findings({
      'at.txt': '${'a' * (_oversize - 2)}\n',
      'over.txt': '${'a' * (_oversize - 1)}\n',
    });

    expect(found, isNot(contains('at.txt')));
    expect(found, contains('over.txt:1: [HYG-9]'));
  });

  test('HYG-10 reports each marker and HYG-11 a trailing tab', () async {
    final found = await _findings({
      'a.txt': '>>>>>>> other\n||||||| base\n',
      'tab.txt': 'x\t\n',
      'empty.txt': '',
    });

    expect(found, contains('a.txt:1: [HYG-10]'));
    expect(found, contains('a.txt:2: [HYG-10]'));
    expect(found, contains('tab.txt:1: [HYG-11]'));
    expect(found, isNot(contains('empty.txt')));
  });

  test('HYG-12 reports every image form', () async {
    final references = [
      '  - uses: docker://alpine:3',
      '    container: node:20',
      '  - run: docker pull docker.io/a/b:v1',
      '  - run: docker pull gcr.io/a/b:v1',
      '  - run: docker pull quay.io/a/b:v1',
      '  - run: docker pull public.ecr.aws/a/b:v1',
      '  - run: docker pull mcr.microsoft.com/a/b:v1',
      '  - {uses: a/b@v1}',
    ];
    final found = await _findings({
      _workflowPath: '${references.join('\n')}\n',
    });

    for (var line = 1; line <= references.length; line++) {
      expect(found, contains('$_workflowPath:$line: [HYG-12]'));
    }
  });

  test('HYG-12 accepts quoted pins, comments and local images', () async {
    final references = [
      '  - uses: "actions/checkout@$_pinnedSha" # v7.0.1',
      "  - {uses: 'a/b@$_pinnedSha'} # v1",
      '  - uses: docker://alpine@sha256:abc',
      '    image: Dockerfile',
      r'    image: ${{ matrix.image }}',
      '  # ghcr.io/a/b:v1',
      '  - run: echo # docker.io/a/b:v1',
    ];
    final found = await _findings({
      _workflowPath: '${references.join('\n')}\n',
      'docs/example.yml': 'uses: a/b@v1\n',
    });

    expect(found, isEmpty);
  });

  test('HYG-13 reports a short checksum', () async {
    final found = await _findings({
      _wrapperPath: 'distributionSha256Sum=abc\n',
    });

    expect(found, contains('$_wrapperPath:1: [HYG-13]'));
  });

  test('HYG-2 and HYG-3 accept valid and excluded entries', () async {
    final found = await _findings({
      _pubspecPath:
          '${_pubspec('domain', '  decimal:\n    version: ^3.2.7-dev.1+2\n')}'
          '  lib:\n    git: https://example.invalid/lib.git\n'
          'dependency_overrides:\n  decimal: 1.0.0\n'
          '  other:\n    path: ../../../other\n',
    });

    expect(found, isEmpty);
  });

  test('HYG-3 reports a path that climbs out of the repository', () async {
    final found = await _findings({
      _pubspecPath: _pubspec('domain', '  app:\n    path: ../../../../app\n'),
      _registryPath: _header,
    });

    expect(found, contains('$_pubspecPath:3: [HYG-3]'));
  });

  test('HYG-6 accepts every permissive licence', () async {
    const licences = [
      'MIT',
      'BSD-2-Clause',
      'BSD-3-Clause',
      'Apache-2.0',
      'Zlib',
      'OFL-1.1',
    ];
    for (final licence in licences) {
      final found = await _findings({
        _registryPath: '$_header| decimal | money | a | $licence |\n',
      });

      expect(found, isEmpty, reason: licence);
    }
  });

  test('HYG-6 reports short and duplicate rows', () async {
    final short = await _findings({
      _registryPath: '$_header| decimal | money | MIT |\n',
    });
    final twice = await _findings({
      _registryPath: '$_header$_decimalRow$_decimalRow',
    });

    expect(short, contains('$_registryPath:3: [HYG-6]'));
    expect(twice, contains('$_registryPath:4: [HYG-6]'));
  });

  test('HYG-6 ignores old problems until a related file is edited', () async {
    final repo = await _repo({
      _registryPath: '$_header| gone | money | a | MIT |\n',
    });
    await _git(repo, ['commit', '-qm', 'test: base']);
    _write(repo, {'note.txt': 'x\n'});
    await _git(repo, ['add', '-A']);

    expect(await _run(repo, ['--staged']), isEmpty);
  });

  test('HYG-6 reports a row made stale by a pubspec edit', () async {
    final repo = await _repo({});
    await _git(repo, ['commit', '-qm', 'test: base']);
    _write(repo, {_pubspecPath: 'name: domain\n'});
    await _git(repo, ['add', '-A']);

    final found = await _run(repo, ['--staged']);

    expect(found, contains('$_registryPath:3: [HYG-6]'));
  });

  test('--staged reads the staged content, not the working tree', () async {
    final repo = await _repo({'.env': 'x\n', 'a.txt': '$_conflictStart a\n'});
    File('${repo.path}/.env').deleteSync();
    _write(repo, {'a.txt': 'clean\n'});

    final found = await _run(repo, ['--staged']);

    expect(found, contains('.env:1: [HYG-7]'));
    expect(found, contains('a.txt:1: [HYG-10]'));
  });

  test('--staged reads names outside ASCII and skips links', () async {
    final repo = await _repo({'café.txt': 'x '});
    Link('${repo.path}/link').createSync('missing ');
    await _git(repo, ['add', '-A']);

    final found = await _run(repo, ['--staged']);

    expect(found, contains('café.txt:1: [HYG-11]'));
    expect(found, isNot(contains('link')));
  });

  test('HYG-1 ignores exclude files outside .gitignore', () async {
    final repo = await _repo({'kept.txt': 'x\n'});
    _write(repo, {'.git/info/exclude': 'kept.txt\n'});

    expect(await _run(repo, ['--all']), isEmpty);
  });

  test('HYG-6 on a pubspec edit reports only what the edit caused', () async {
    final repo = await _repo({
      _registryPath: '$_header| decimal | | a | MIT |\n',
    });
    await _git(repo, ['commit', '-qm', 'test: base']);
    _write(repo, {
      _pubspecPath: _pubspec('domain', '  decimal: ^3.2.7\n  uuid: ^4.0.0\n'),
    });
    await _git(repo, ['add', '-A']);

    final found = await _run(repo, ['--staged']);

    expect(found, contains('$_pubspecPath:4: [HYG-6]'));
    expect(found, isNot(contains('$_registryPath:')));
  });

  test('--staged HYG-6 reads the staged registry and pubspecs', () async {
    final repo = await _repo({});
    await _git(repo, ['commit', '-qm', 'test: base']);
    final added = _pubspec('domain', '  decimal: ^3.2.7\n  uuid: ^4.0.0\n');
    _write(repo, {_pubspecPath: added});
    await _git(repo, ['add', '-A']);
    _write(repo, {
      _registryPath: '$_header$_decimalRow| uuid | ids | a | MIT |\n',
      _pubspecPath: _pubspec('domain', '  decimal: ^3.2.7\n'),
    });

    final found = await _run(repo, ['--staged']);

    expect(found, contains('$_pubspecPath:4: [HYG-6]'));
  });

  test('HYG-3 allows an explicit pub.dev source', () async {
    final found = await _findings({
      _pubspecPath: _pubspec(
        'domain',
        '  decimal:\n    hosted: https://pub.dev\n    version: ^3.2.7\n'
            '  uuid:\n    hosted:\n      url: https://pub.dev/\n'
            '    version: ^4.0.0\n',
      ),
      _registryPath: '$_header$_decimalRow| uuid | ids | a | MIT |\n',
    });

    expect(found, isEmpty);
  });

  test('HYG-12 reads the image inside a container object', () async {
    final references = [
      "  container: { image: 'node@sha256:abc' }",
      '  container: { image: node:20 }',
    ];
    final found = await _findings({
      _workflowPath: '${references.join('\n')}\n',
    });

    expect(found, isNot(contains('$_workflowPath:1:')));
    expect(found, contains('$_workflowPath:2: [HYG-12]'));
  });

  test(
    'HYG-1 reports every ignored file when a .gitignore is edited',
    () async {
      final repo = await _repo({'app/old.log': 'x\n'});
      await _git(repo, ['commit', '-qm', 'test: base']);
      _write(repo, {'.gitignore': '*.log\n'});
      await _git(repo, ['add', '.gitignore']);

      final staged = await _run(repo, ['--staged']);
      await _git(repo, ['commit', '-qm', 'test: ignore']);
      final based = await _run(repo, ['--base', 'HEAD~1']);

      for (final found in [staged, based]) {
        expect(found, contains('app/old.log:1: [HYG-1]'));
      }
    },
  );

  test('HYG-14 reports golden images and test screenshots', () async {
    const paths = [
      'app/test/goldens/a.txt',
      'goldens/b.txt',
      'app/test/ui/c.PNG',
      'test/d.jpg',
      'packages/ocr/test/e.jpeg',
    ];
    final found = await _findings({for (final path in paths) path: 'x\n'});

    for (final path in paths) {
      expect(found, contains('$path:1: [HYG-14]'));
    }
  });

  test('HYG-14 allows fixtures, screenshots and other images', () async {
    final found = await _findings({
      'packages/ocr/test/fixtures/a.png': 'x\n',
      'docs/screenshots/test/b.png': 'x\n',
      'app/assets/c.png': 'x\n',
      'app/latest/d.png': 'x\n',
    });

    expect(found, isEmpty);
  });

  test('HYG-14 ignores a deleted golden image', () async {
    final repo = await _repo({'app/test/a.png': 'x\n'});
    await _git(repo, ['commit', '-qm', 'test: base']);
    await _git(repo, ['rm', '-q', 'app/test/a.png']);

    expect(await _run(repo, ['--staged']), isEmpty);
  });
}

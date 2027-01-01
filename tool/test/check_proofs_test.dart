import 'dart:io';

import 'package:test/test.dart';

import 'support/temp_repo.dart';

const _scripts = ['check_proofs.sh', 'git_environment.sh'];
const _cases = 'packages/analysis/test/generated/share_cases.g.dart';
const _generated = 'generated cases\n';
const _systemPath = '/usr/bin:/bin';
const _passed =
    'check_proofs: proofs, axiom audit, kernel replay and generated cases '
    'passed';

const _fakeLake = r'''
#!/usr/bin/env bash
case "$*" in
  build) exit "${BUILD_STATUS:-0}" ;;
  'build Canary CanaryUnchecked') exit 0 ;;
  'env lean --run Audit.lean Canary')
    for name in ${REJECTED-usesSorry usesCustomAxiom usesNativeDecide}; do
      echo "disallowed axiom: Canary.$name uses an axiom"
    done
    exit 1 ;;
  'env leanchecker CanaryUnchecked')
    echo "${UNCHECKED_REPORT-CanaryUnchecked.skipsKernel}"
    exit "${UNCHECKED_STATUS:-1}" ;;
  'env leanchecker SpendWise.Shares.Model') exit "${REPLAY_STATUS:-0}" ;;
  'env lean --run Audit.lean') exit "${AUDIT_STATUS:-0}" ;;
  'env lean --run GenerateCases.lean '*)
    folder="${@: -1}/packages/analysis/test/generated"
    mkdir -p "$folder"
    echo 'generated cases' > "$folder/share_cases.g.dart" ;;
  *) exit 64 ;;
esac
''';

Future<Directory> _repo({String? cases = _generated}) async {
  final scripts = {
    for (final name in _scripts) 'tool/$name': File(name).readAsStringSync(),
  };
  final repo = await indexedRepo('check_proofs', {
    ...scripts,
    'bin/lake': _fakeLake,
    'proofs/lean-toolchain': '',
    'proofs/SpendWise/Shares/Model.lean': '',
    _cases: ?cases,
  });
  await Process.run('chmod', ['+x', '${repo.path}/bin/lake']);
  return repo;
}

Future<ProcessResult> _check(
  Directory repo, {
  List<String> arguments = const [],
  Map<String, String> lake = const {},
  bool withLake = true,
}) {
  final path = withLake ? '${repo.path}/bin:$_systemPath' : _systemPath;
  return Process.run(
    'bash',
    ['${repo.path}/tool/check_proofs.sh', ...arguments],
    workingDirectory: '${repo.path}/proofs',
    environment: {...lake, 'PATH': path},
    includeParentEnvironment: false,
  );
}

String _casesOf(Directory repo) =>
    File('${repo.path}/$_cases').readAsStringSync();

void main() {
  for (final arguments in [
    ['--all'],
    ['--update', '--update'],
    [''],
  ]) {
    test('rejects the arguments $arguments with the usage', () async {
      final result = await _check(await _repo(), arguments: arguments);

      expect(result.exitCode, 2);
      expect(result.stderr, contains('usage:'));
    });
  }

  test('names the setup guide when lake is missing', () async {
    final result = await _check(await _repo(), withLake: false);

    expect(result.exitCode, 1);
    expect(result.stderr, contains('proofs/README.md'));
  });

  test('passes when the committed cases match', () async {
    final result = await _check(await _repo());

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(result.stdout, contains(_passed));
  });

  final outdated = <String, String?>{'stale': 'old cases\n', 'missing': null};
  for (final MapEntry(key: state, value: cases) in outdated.entries) {
    test('fails on a $state cases file and leaves it alone', () async {
      final repo = await _repo(cases: cases);

      final result = await _check(repo);

      expect(result.exitCode, 1);
      expect(result.stdout, contains('+generated cases'));
      expect(result.stderr, contains('run tool/check_proofs.sh --update'));
      expect(File('${repo.path}/$_cases').existsSync(), cases != null);
    });

    test('--update writes a $state cases file', () async {
      final repo = await _repo(cases: cases);

      final result = await _check(repo, arguments: ['--update']);

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(_casesOf(repo), _generated);
    });
  }

  final failures = <String, Map<String, String>>{
    'the build fails': {'BUILD_STATUS': '1'},
    'the audit fails': {'AUDIT_STATUS': '1'},
    'the kernel replay fails': {'REPLAY_STATUS': '1'},
    'the kernel replay accepts the canary': {'UNCHECKED_STATUS': '0'},
    'the kernel replay fails for another reason': {'UNCHECKED_REPORT': ''},
    'the audit accepts the canary': {'REJECTED': ''},
    'the audit misses one canary': {'REJECTED': 'usesSorry usesCustomAxiom'},
  };
  for (final MapEntry(key: name, value: lake) in failures.entries) {
    test('fails without writing cases when $name', () async {
      final repo = await _repo(cases: 'old cases\n');

      final result = await _check(repo, arguments: ['--update'], lake: lake);

      expect(result.exitCode, isNot(0));
      expect(result.stdout, isNot(contains('passed')));
      expect(_casesOf(repo), 'old cases\n');
    });
  }
}

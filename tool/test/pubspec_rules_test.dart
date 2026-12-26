import 'package:test/test.dart';

import '../pubspec_rules.dart';
import 'support/memory_files.dart';

const _override = 'dependency_overrides:\n  meta: ^1.0.0\n';

void main() {
  test('checks the root and every workspace member', () {
    const files = MemoryFiles({
      'pubspec.yaml': 'workspace:\n  - extra\n$_override',
      'extra/pubspec.yaml': _override,
    });

    final findings = pubspecFindings(const [], null, files: files);

    expect(findings.map((finding) => '$finding'), [
      startsWith('extra/pubspec.yaml:2: [BOUND-20]'),
      startsWith('pubspec.yaml:4: [BOUND-20]'),
    ]);
  });
}

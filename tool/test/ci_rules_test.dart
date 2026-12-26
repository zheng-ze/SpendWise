import 'package:test/test.dart';

import '../ci_rules.dart';

const _roots = ['packages/domain', 'packages/spendwise_lints', 'app', 'tool'];

PathRule _rule(String path) => ruleFor(path, _roots);

void main() {
  group('the first matching rule wins', () {
    test('a markdown file under tool/ is documentation', () {
      expect(_rule('tool/README.md').isCode, isFalse);
    });

    test('flow tooling runs the flows although it is under tool/', () {
      expect(_rule('tool/flow_shards.dart').flows, allPlatforms);
    });

    test('a tool test is plain repository tooling', () {
      final rule = _rule('tool/test/ci_plan_test.dart');

      expect(rule.selectsEverything, isTrue);
      expect(rule.flows, isEmpty);
    });

    test('a pubspec inside the lint plugin counts as a dependency change', () {
      final rule = _rule('packages/spendwise_lints/pubspec.yaml');

      expect(rule.selectsEverything, isTrue);
    });

    test('platform-dependent Dart runs every platform', () {
      final rule = _rule('app/lib/ui/shell/shell_providers.dart');

      expect(rule.flows, allPlatforms);
      expect(rule.followsImports, isTrue);
    });
  });

  group('tooling that runs everything and all flows', () {
    for (final path in [
      'app/pubspec.yaml',
      'app/pubspec.lock',
      '.github/actions/setup-flutter/action.yml',
      '.github/workflows/integration.yml',
      'tool/integration_devices.dart',
      'tool/ci_gate.sh',
      'tool/dart_imports.dart',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isTrue);
        expect(_rule(path).flows, allPlatforms);
      });
    }
  });

  group('tooling that runs everything and no flows', () {
    for (final path in [
      'tool/conventions.dart',
      '.github/workflows/quality.yml',
      '.githooks/pre-commit',
      'analysis_options.yaml',
      'app/analysis_options.yaml',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isTrue);
        expect(_rule(path).flows, isEmpty);
      });
    }
  });

  group('unrecognised paths', () {
    for (final path in [
      'packages/unlisted/lib/a.dart',
      'app/stray.dart',
      'dart_test.yaml',
      '.gitignore',
    ]) {
      test(path, () {
        expect(_rule(path), same(unrecognisedRule));
      });
    }
  });

  group('arm64', () {
    for (final path in [
      'app/android/build.gradle.kts',
      'packages/ocr/lib/ocr.dart',
      'packages/domain/pubspec.yaml',
      'app/pubspec.lock',
      '.github/actions/setup-flutter/action.yml',
      '.github/workflows/integration.yml',
    ]) {
      test('builds for $path', () {
        expect(arm64Paths.hasMatch(path), isTrue);
      });
    }

    test('skips app Dart', () {
      expect(arm64Paths.hasMatch('app/lib/main.dart'), isFalse);
    });
  });

  group('lockfile integrity', () {
    for (final path in [
      'app/pubspec.yaml',
      'app/pubspec.lock',
      '.github/workflows/security.yml',
      '.github/actions/setup-flutter/action.yml',
    ]) {
      test('checks for $path', () {
        expect(lockfilePaths.hasMatch(path), isTrue);
      });
    }

    test('skips other workflows', () {
      expect(lockfilePaths.hasMatch('.github/workflows/quality.yml'), isFalse);
    });
  });
}

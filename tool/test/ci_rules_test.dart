import 'package:test/test.dart';

import '../ci_rules.dart';

const _roots = ['packages/domain', 'packages/spendwise_lints', 'app', 'tool'];

const _entryImports = {'tool/flow_shards.dart', 'tool/helper.md'};

PathRule _rule(String path) => ruleFor(path, _roots, _entryImports);

void main() {
  group('the first matching rule wins', () {
    test('a markdown file under tool/ is documentation', () {
      expect(_rule('tool/README.md').isCode, isFalse);
    });

    test('an entry point import runs the flows although it is under tool/', () {
      expect(_rule('tool/flow_shards.dart').flows, allPlatforms);
    });

    test('documentation wins over an entry point import', () {
      expect(_rule('tool/helper.md').isCode, isFalse);
    });

    test('a pubspec inside the lint plugin counts as a dependency change', () {
      final rule = _rule('packages/spendwise_lints/pubspec.yaml');

      expect(rule.selectsEverything, isTrue);
    });

    test('platform-dependent Dart runs every platform', () {
      final rule = _rule('app/lib/ui/common/layout/layout_mode.dart');

      expect(rule.flows, allPlatforms);
      expect(rule.followsImports, isTrue);
    });
  });

  group('tooling that runs everything and all flows', () {
    for (final path in [
      'app/pubspec.yaml',
      'pubspec.lock',
      '.github/actions/setup-flutter/action.yml',
      '.github/workflows/integration.yml',
      'tool/flow_shards.dart',
      'tool/ci_gate.sh',
      'tool/packages.txt',
      'tool/pubspec.yaml',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isTrue);
        expect(_rule(path).flows, allPlatforms);
      });
    }
  });

  group('tooling that runs everything and no flows', () {
    for (final path in [
      '.github/workflows/quality.yml',
      'analysis_options.yaml',
      'app/analysis_options.yaml',
      'tool/analysis_options.yaml',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isTrue);
        expect(_rule(path).flows, isEmpty);
      });
    }
  });

  group('general tooling analyzes every package only', () {
    for (final path in [
      'tool/conventions.dart',
      'tool/analyze_changed.sh',
      'tool/test/ci_plan_test.dart',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isFalse);
        expect(_rule(path).analyzesEveryPackage, isTrue);
        expect(_rule(path).flows, isEmpty);
      });
    }
  });

  group('repository automation selects no package', () {
    for (final path in [
      '.github/ISSUE_TEMPLATE/ticket.yml',
      '.github/dependabot.yml',
      '.github/zizmor.yml',
      '.github/workflows/security.yml',
      '.github/workflows/pull-request-text.yml',
      '.githooks/pre-commit',
    ]) {
      test(path, () {
        expect(_rule(path).selectsEverything, isFalse);
        expect(_rule(path).analyzesEveryPackage, isFalse);
        expect(_rule(path).isCode, isTrue);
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
      'pubspec.lock',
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
      'pubspec.lock',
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

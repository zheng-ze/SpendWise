import 'package:test/test.dart';

import '../ci_rules.dart';
import '../integration_plan.dart';

const _roots = ['packages/domain', 'packages/spendwise_lints', 'app', 'tool'];

const Map<String, Set<String>> _toolingImports = {
  runnerEntryPoint: {'tool/flow_shards.dart', 'tool/helper.md'},
  plannerEntryPoint: {'tool/flow_shards.dart', 'tool/repo_files.dart'},
};

PathRule _rule(String path) => ruleFor(path, _roots, _toolingImports);

void main() {
  group('the first matching rule wins', () {
    test('a markdown file under tool/ is documentation', () {
      expect(_rule('tool/README.md').isCode, isFalse);
    });

    test('a file the flow runner imports runs every platform, although the '
        'planner imports it too', () {
      expect(_rule('tool/flow_shards.dart').flows, allPlatforms);
    });

    test('a file only the planner imports runs the flows on Linux', () {
      final rule = _rule('tool/repo_files.dart');

      expect(rule.flows, {FlowPlatform.linux});
      expect(rule.selectsEverything, isTrue);
    });

    test('documentation wins over a flow runner import', () {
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

  group('Dart without UI or platform code runs reached flows on Linux', () {
    for (final path in [
      'packages/domain/lib/money.dart',
      'app/lib/boot/app_boot.dart',
      'app/lib/ledger/ledger.dart',
      'app/lib/persistence/store/drift_ledger_store.dart',
      'app/lib/settings/app_settings.dart',
    ]) {
      test(path, () {
        final rule = _rule(path);

        expect(rule.flowsWhenReached, {FlowPlatform.linux});
        expect(rule.followsImports, isTrue);
        expect(rule.marksPackage, isTrue);
      });
    }
  });

  group('other Dart runs reached flows on a phone and a desktop', () {
    for (final path in [
      'app/lib/main.dart',
      'app/lib/ui/shell/app_shell.dart',
      'app/lib/import/money_manager/money_manager_importer.dart',
      'app/integration_test/support/flow_app.dart',
    ]) {
      test(path, () {
        expect(_rule(path).flowsWhenReached, {
          FlowPlatform.android,
          FlowPlatform.linux,
        });
      });
    }
  });

  group('unrecognised paths', () {
    for (final path in [
      'packages/unlisted/lib/a.dart',
      'app/stray.dart',
      'dart_test.yaml',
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

  group('proofs', () {
    for (final path in [
      'proofs/SpendWise/Shares/Model.lean',
      'proofs/lakefile.toml',
      'proofs/lean-toolchain',
      'proofs/lake-manifest.json',
      'packages/analysis/test/generated/share_cases.g.dart',
      'packages/domain/test/generated/balance_cases.g.dart',
      'tool/check_proofs.sh',
      '.github/workflows/proofs.yml',
    ]) {
      test('checks for $path', () {
        expect(proofPaths.hasMatch(path), isTrue);
      });
    }

    for (final path in [
      'proofs/README.md',
      'packages/analysis/lib/percent_shares.dart',
      '.github/workflows/quality.yml',
      '.github/workflows/security.yml',
    ]) {
      test('skips $path', () {
        expect(proofPaths.hasMatch(path), isFalse);
      });
    }

    test('are not code for the tool tests', () {
      expect(_rule('proofs/lakefile.toml').isCode, isFalse);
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

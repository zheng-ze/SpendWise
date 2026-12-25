import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test/test.dart';
import 'package:test_support/ledger_properties.dart';

import 'property_run_settings.dart';

const _cycles = 20;
const _steps = 30;
const _shrunkSteps = 2;

List<LedgerChange> _dropLastChange(List<LedgerChange> changes) =>
    changes.isEmpty ? changes : changes.sublist(0, changes.length - 1);

void main() {
  group('a replay that loses a change', () {
    late List<String> shrunk;

    setUp(() => shrunk = []);

    tearDown(() {
      expect(shrunk, isNotEmpty);
      expect(shrunk.length, lessThanOrEqualTo(_shrunkSteps));
    });

    property('is falsified and shrunk, seed $propertySeed', () {
      runBehavior(
        LedgerBehavior(replayed: _dropLastChange),
        seed: propertySeed,
        maxCycles: _cycles,
        maxSteps: _steps,
        maxCommandTries: _steps * 3,
        maxShrinkingCycles: 2000,
        ignoreFalsify: true,
        onFalsify: (example) => shrunk.addAll(
          example.falsifyingSteps.map((step) => step.command.description),
        ),
      );
    });
  });
}

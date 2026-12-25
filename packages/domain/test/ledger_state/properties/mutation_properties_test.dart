import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test/test.dart';
import 'package:test_support/ledger_properties.dart';

import 'property_run_settings.dart';

const _cycles = 1000;
const _steps = 50;
const _timeout = Timeout(Duration(minutes: 5));

const Set<LedgerOpKind> _neverRejects = {
  LedgerOpKind.resolvePlans,
  LedgerOpKind.replaceContents,
};

void main() {
  property('mutations hold every property, seed $propertySeed', () {
    final tally = <LedgerOpKind, Set<LedgerOutcome>>{};
    final behavior = LedgerBehavior(tally: tally);
    runBehavior(
      behavior,
      seed: propertySeed,
      maxCycles: propertyRuns(_cycles),
      maxSteps: _steps,
      maxCommandTries: _steps * 3,
      maxShrinkingCycles: 2000,
      tearDown: () {
        if (behavior.failures.hasFailed) return;
        _expectEveryKindExercised(tally);
      },
    );
  }, timeout: _timeout);
}

void _expectEveryKindExercised(LedgerTally tally) {
  final neverChanged = [
    for (final kind in LedgerOpKind.values)
      if (!(tally[kind]?.contains(LedgerOutcome.changed) ?? false)) kind,
  ];
  final neverDeclined = [
    for (final kind in LedgerOpKind.values)
      if (!_neverRejects.contains(kind) &&
          (tally[kind]?.every((seen) => seen == LedgerOutcome.changed) ?? true))
        kind,
  ];
  expect(neverChanged, isEmpty);
  expect(neverDeclined, isEmpty);
}

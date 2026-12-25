import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:kiri_check/stateful_test.dart';
import 'package:test_support/src/ledger_properties/check_ledger_step.dart';
import 'package:test_support/src/ledger_properties/ledger_op.dart';
import 'package:test_support/src/ledger_properties/property_fixture.dart';

typedef LedgerTally = Map<LedgerOpKind, Set<LedgerOutcome>>;

Arbitrary<List<int>> ledgerPicks() => list(
  integer(min: 0, max: ledgerOpPickLimit - 1),
  minLength: ledgerOpPickCount,
  maxLength: ledgerOpPickCount,
);

class LedgerBehavior extends Behavior<int, LedgerState> {
  LedgerBehavior({this.tally, this.replayed});

  final LedgerTally? tally;

  final ReplayedChanges? replayed;

  var _hasFailed = false;

  bool get hasFailed => _hasFailed;

  @override
  int initialState() => 0;

  @override
  LedgerState createSystem(int state) => propertyFixture();

  @override
  List<Command<int, LedgerState>> generateCommands(int state) => [
    for (final kind in LedgerOpKind.values) _command(kind),
  ];

  @override
  void destroySystem(LedgerState system) {}

  Command<int, LedgerState> _command(LedgerOpKind kind) => Action(
    kind.name,
    ledgerPicks(),
    nextState: (state, picks) {},
    run: (ledger, picks) => _step(ledger, LedgerOp(kind, picks)),
  );

  void _step(LedgerState ledger, LedgerOp op) {
    var passed = false;
    try {
      final outcome = checkLedgerStep(ledger, op, replayed: replayed);
      tally?.putIfAbsent(op.kind, () => {}).add(outcome);
      passed = true;
    } finally {
      _hasFailed = _hasFailed || !passed;
    }
  }
}

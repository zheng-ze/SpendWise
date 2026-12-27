import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/boot/ledger_reads.dart';
import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger_commands.dart';

class Ledger extends ChangeNotifier implements LedgerReads {
  new({LedgerState? state, EventBus? bus})
    : _state = state ?? LedgerState(),
      bus = bus ?? EventBus();

  final LedgerState _state;

  final EventBus bus;

  @override
  late final LedgerView state = LedgerView.of(_state);

  late final LedgerCommands commands = createCommands(_mutate);

  @protected
  @visibleForTesting
  LedgerCommands createCommands(LedgerCommit commit) => LedgerCommands(commit);

  int _revision = 0;

  @override
  int get revision => _revision;

  List<LedgerChange> _mutate(List<LedgerChange> Function(LedgerState) mutator) {
    assert(
      ChangeNotifier.debugAssertNotDisposed(this),
      'The ledger was used after being disposed.',
    );

    final changes = mutator(_state);
    assert(() {
      _state.assertInvariants();
      return true;
    }(), 'Ledger invariants must hold after every mutation.');
    return _commit(changes);
  }

  List<LedgerChange> _commit(List<LedgerChange> changes) {
    if (changes.isEmpty) return changes;
    _revision += 1;
    bus.publish(changes);
    notifyListeners();
    return changes;
  }

  List<LedgerChange> replaceContents(LedgerState replacement) =>
      _mutate((state) => state.replaceContents(replacement));

  @override
  List<TransactionCategory> categories(CategoryKind kind) =>
      _state.categoriesGroupedByParent(kind);
}

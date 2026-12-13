import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/event_bus.dart';
import 'package:spendwise/ledger/ledger_commands.dart';

class Ledger extends ChangeNotifier {
  Ledger({LedgerState? state, EventBus? bus})
    : _state = state ?? LedgerState(),
      bus = bus ?? EventBus();

  final LedgerState _state;

  final EventBus bus;

  late final LedgerView state = LedgerView.of(_state);

  late final LedgerCommands commands = createCommands(_mutate);

  @protected
  @visibleForTesting
  LedgerCommands createCommands(LedgerCommit commit) => LedgerCommands(commit);

  int _revision = 0;

  int get revision => _revision;

  // MARK: - Commit

  List<LedgerChange> _mutate(List<LedgerChange> Function(LedgerState) mutator) {
    assert(ChangeNotifier.debugAssertNotDisposed(this));

    final changes = mutator(_state);
    assert(() {
      _state.assertInvariants();
      return true;
    }());
    return _commit(changes);
  }

  List<LedgerChange> _commit(List<LedgerChange> changes) {
    if (changes.isEmpty) return changes;
    _revision += 1;
    bus.publish(changes);
    notifyListeners();
    return changes;
  }

  // MARK: - Replace

  List<LedgerChange> replaceContents(LedgerState replacement) =>
      _mutate((state) => state.replaceContents(replacement));

  // MARK: - Queries

  List<TransactionCategory> categories(CategoryKind kind) =>
      _state.categoriesGroupedByParent(kind);
}

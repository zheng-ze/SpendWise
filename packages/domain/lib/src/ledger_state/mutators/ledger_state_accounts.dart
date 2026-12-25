part of '../ledger_state.dart';

extension LedgerStateAccounts on LedgerState {
  List<LedgerChange> _addAccount(Account account) {
    if (_moneySources.containsKey(account.id)) {
      throw IdCollision(account.id);
    }
    _requireStorable(account.id, account.lifecycle);
    final stored = account
        .withNormalizedStatementDay()
        .withEligibleTransferFlag()
        .withSubPockets(const {});
    _moneySources[stored.id] = AccountSource(stored);
    return _checked([UpsertAccount(stored)]);
  }

  List<LedgerChange> _updateAccount(Account account) {
    final existing = _moneySources[account.id]?.asAccount;
    if (existing == null) throw UnknownAccount(account.id);

    final stored = account
        .withNormalizedStatementDay()
        .withEligibleTransferFlag()
        .withSubPockets(existing.subPocketIDs)
        .settingLifecycle(_editableLifecycle(existing.lifecycle));
    _moneySources[stored.id] = AccountSource(stored);
    return _checked([UpsertAccount(stored), ..._alignPocketsWith(stored)]);
  }

  List<LedgerChange> _deleteAccount(String rawID) {
    final id = normalizedID(rawID);
    final account = _moneySources[id]?.asAccount;
    if (account == null || !account.lifecycle.isActive) return _checked([]);

    final changes = _moveAccountTree(
      account,
      from: LifecycleState.active,
      to: LifecycleState.archived,
    );
    return _checked([
      ...changes,
      ..._removePlansReferencing({id, ...account.subPocketIDs}),
    ]);
  }

  List<LedgerChange> _restoreAccount(String rawID) {
    final id = normalizedID(rawID);
    final account = _moneySources[id]?.asAccount;
    if (account == null || account.lifecycle != LifecycleState.archived) {
      return _checked([]);
    }

    return _checked(
      _moveAccountTree(
        account,
        from: LifecycleState.archived,
        to: LifecycleState.active,
      ),
    );
  }

  List<LedgerChange> _alignPocketsWith(Account account) {
    final changes = <LedgerChange>[];
    final pockets = account.subPocketIDs
        .map((id) => _moneySources[id]?.asPocket)
        .nonNulls;
    for (final pocket in pockets) {
      final eligible = pocket.withEligibleTransferFlag(account.type);
      final aligned = account.lifecycle.isAtLeastAsAliveAs(eligible.lifecycle)
          ? eligible
          : eligible.settingLifecycle(account.lifecycle);
      if (aligned == pocket) continue;

      _moneySources[aligned.id] = PocketSource(aligned);
      changes.add(UpsertPocket(aligned));
    }
    return changes;
  }

  List<LedgerChange> _moveAccountTree(
    Account account, {
    required LifecycleState from,
    required LifecycleState to,
  }) {
    final moved = account.settingLifecycle(to);
    _moneySources[moved.id] = AccountSource(moved);
    final changes = <LedgerChange>[UpsertAccount(moved)];

    for (final pocketID in moved.subPocketIDs) {
      final pocket = _moneySources[pocketID]?.asPocket;
      if (pocket == null || pocket.lifecycle != from) continue;

      final movedPocket = pocket.settingLifecycle(to);
      _moneySources[pocketID] = PocketSource(movedPocket);
      changes.add(UpsertPocket(movedPocket));
    }
    return changes;
  }
}

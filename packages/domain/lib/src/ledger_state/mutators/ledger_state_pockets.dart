part of '../ledger_state.dart';

extension LedgerStatePockets on LedgerState {
  List<LedgerChange> _addPocket(SubPocket pocket, String rawAccountID) {
    final accountID = normalizedID(rawAccountID);
    final parent = _moneySources[accountID]?.asAccount;
    if (parent == null) throw UnknownAccount(accountID);
    if (_moneySources.containsKey(pocket.id)) throw IdCollision(pocket.id);
    if (!parent.lifecycle.isActive) throw InactiveReference(accountID);
    _requireStorable(pocket.id, pocket.lifecycle);

    final linked = parent.addSubPocket(pocket.id);
    final eligible = pocket.withEligibleTransferFlag(parent.type);
    _moneySources[eligible.id] = PocketSource(eligible);
    _moneySources[linked.id] = AccountSource(linked);
    return _checked([UpsertPocket(eligible), UpsertAccount(linked)]);
  }

  List<LedgerChange> _updatePocket(SubPocket pocket) {
    final existing = _moneySources[pocket.id]?.asPocket;
    if (existing == null) throw UnknownHolder(pocket.id);

    final requested = pocket.settingLifecycle(
      _editableLifecycle(existing.lifecycle),
    );
    final alive = _willOutliveParentAccount(requested)
        ? requested.settingLifecycle(existing.lifecycle)
        : requested;
    final parent = _owningAccount(pocket.id);
    final stored = parent == null
        ? alive
        : alive.withEligibleTransferFlag(parent.type);
    _moneySources[stored.id] = PocketSource(stored);
    return _checked([UpsertPocket(stored)]);
  }

  List<LedgerChange> _deletePocket(String rawID) {
    final id = normalizedID(rawID);
    final pocket = _moneySources[id]?.asPocket;
    if (pocket == null || !pocket.lifecycle.isActive) return _checked([]);

    final archived = pocket.settingLifecycle(LifecycleState.archived);
    _moneySources[id] = PocketSource(archived);
    return _checked([UpsertPocket(archived)]);
  }

  List<LedgerChange> _restorePocket(String rawID) {
    final id = normalizedID(rawID);
    final pocket = _moneySources[id]?.asPocket;
    if (pocket == null || pocket.lifecycle != LifecycleState.archived) {
      return _checked([]);
    }
    final restored = pocket.settingLifecycle(LifecycleState.active);
    if (_willOutliveParentAccount(restored)) return _checked([]);

    _moneySources[id] = PocketSource(restored);
    return _checked([UpsertPocket(restored)]);
  }

  bool _willOutliveParentAccount(SubPocket pocket) {
    final parent = _owningAccount(pocket.id);
    return !(parent?.lifecycle.isAtLeastAsAliveAs(pocket.lifecycle) ?? false);
  }
}

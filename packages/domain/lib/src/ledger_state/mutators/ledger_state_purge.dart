part of '../ledger_state.dart';

extension LedgerStatePurge on LedgerState {
  List<LedgerChange> purgeAccount(String rawID) {
    final id = normalizedID(rawID);
    final account = _moneySources[id]?.asAccount;
    if (account == null || account.lifecycle != LifecycleState.archived) {
      return _checked([]);
    }

    final changes = [
      for (final pocketID in account.subPocketIDs.toList())
        if (_moneySources[pocketID]?.asPocket != null)
          ..._purgeHolder(pocketID),
    ];

    return _checked([...changes, ..._purgeHolder(id)]);
  }

  List<LedgerChange> purgePocket(String rawID) {
    final id = normalizedID(rawID);
    final pocket = _moneySources[id]?.asPocket;
    if (pocket == null || pocket.lifecycle != LifecycleState.archived) {
      return _checked([]);
    }
    return _checked(_purgeHolder(id));
  }

  List<LedgerChange> _purgeHolder(String holderID) {
    final planChanges = _removePlansReferencing({holderID});
    final kept = _isHolderReferenced(holderID)
        ? _moneySources[holderID]?.settingLifecycle(
            LifecycleState.referenceOnly,
          )
        : null;
    if (kept != null) {
      _moneySources[holderID] = kept;
      return [...planChanges, LedgerChange.upsertSource(kept)];
    }

    final pocket = _moneySources[holderID]?.asPocket;
    if (pocket != null) {
      return [...planChanges, ..._detachAndTombstonePocket(holderID)];
    }

    _moneySources.remove(holderID);
    return [...planChanges, DeleteMoneySource(holderID)];
  }

  List<LedgerChange> _detachAndTombstonePocket(String pocketID) {
    final parent = _owningAccount(pocketID);
    final changes = <LedgerChange>[];

    if (parent != null) {
      final detached = parent.removeSubPocket(pocketID);
      _moneySources[detached.id] = AccountSource(detached);
      changes.add(UpsertAccount(detached));
    }

    _moneySources.remove(pocketID);
    changes.add(DeleteMoneySource(pocketID));
    return changes;
  }

  List<LedgerChange> purgeCategory(String rawID) {
    final id = normalizedID(rawID);
    final category = _categories[id];
    if (category == null || category.lifecycle != LifecycleState.archived) {
      return _checked([]);
    }

    final childChanges = [
      for (final child in _children(id)) ..._purgeCategoryRow(child),
    ];
    return _checked([..._purgeCategoryRow(category), ...childChanges]);
  }

  List<LedgerChange> _purgeCategoryRow(TransactionCategory category) {
    if (_isCategoryReferenced(category.id)) {
      final kept = category.settingLifecycle(LifecycleState.referenceOnly);
      _categories[kept.id] = kept;
      return [UpsertCategory(kept), ..._removeCategoryDependents(kept.id)];
    }

    _categories.remove(category.id);
    return [
      DeleteCategory(category.id),
      ..._removeCategoryDependents(category.id),
    ];
  }

  List<LedgerChange> _removeCategoryDependents(String categoryID) => [
    ..._removePlansCategorized(categoryID),
    ..._removeBudgetCategorized(categoryID),
  ];
}

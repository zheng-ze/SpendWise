import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/plans/plan_projection.dart';

// MARK: - Constants
const _unknownCategoryLabel = 'Unknown';
const _restorePrefix = 'Restore ';
const _changeCategoryLabel = 'Change category';
const _deletePlanLabel = 'Delete plan';
const _missedInfix = ' missed ';
const _andOneMoreDate = ' and 1 more date';
const _andPrefix = ' and ';
const _moreDatesSuffix = ' more dates';
const _singleExtraDateCount = 1;
const _zeroAmountReason = 'Its amount is zero.';
const _categoryInBinReasonPrefix = 'Its category, ';
const _categoryInBinReasonSuffix = ', is in the recycle bin.';
const _categoryUnavailableReasonSuffix = ', was permanently deleted.';
const _categoryUnavailableNoNameReason =
    'Its category was permanently deleted.';
const _categoryMismatchReasonSuffix = ", doesn't match this plan.";
const _sourceHolderReasonPrefix = 'Its account, ';
const _destinationHolderReasonPrefix = 'The account it transfers to, ';
const _holderInBinReasonSuffix = ', is in the recycle bin.';
const _holderUnavailableReasonSuffix = ', was permanently deleted.';
const _sourceUnavailableNoNameReason = 'Its account was permanently deleted.';
const _destinationUnavailableNoNameReason =
    'The account it transfers to was permanently deleted.';

// MARK: - Notice
enum PlanAttentionAction { restore, changeCategory, deletePlan }

@immutable
class PlanAttentionNotice {
  const PlanAttentionNotice({
    required this.planID,
    required this.title,
    required this.reason,
    required this.primaryAction,
    required this.primaryLabel,
    this.secondaryAction,
    this.secondaryLabel,
  });

  final String planID;
  final String title;
  final String reason;
  final PlanAttentionAction primaryAction;
  final String primaryLabel;
  final PlanAttentionAction? secondaryAction;
  final String? secondaryLabel;

  @override
  bool operator ==(Object other) =>
      other is PlanAttentionNotice &&
      other.planID == planID &&
      other.title == title &&
      other.reason == reason &&
      other.primaryAction == primaryAction &&
      other.primaryLabel == primaryLabel &&
      other.secondaryAction == secondaryAction &&
      other.secondaryLabel == secondaryLabel;

  @override
  int get hashCode => Object.hash(
    planID,
    title,
    reason,
    primaryAction,
    primaryLabel,
    secondaryAction,
    secondaryLabel,
  );
}

// MARK: - Mapper
List<PlanAttentionNotice> planAttentionNotices(
  LedgerState state,
  List<BlockedPlan> blocked,
) {
  final known = [
    for (final item in blocked)
      if (state.plans[item.planID] != null) item,
  ];
  known.sort((a, b) => _compareBlocked(state, a, b));

  return [for (final item in known) _notice(state, item)];
}

int _compareBlocked(LedgerState state, BlockedPlan a, BlockedPlan b) {
  final byDate = a.firstMissed.compareTo(b.firstMissed);
  if (byDate != 0) return byDate;

  final byName = _planName(state, a).compareTo(_planName(state, b));
  if (byName != 0) return byName;

  return a.planID.compareTo(b.planID);
}

String _planName(LedgerState state, BlockedPlan blocked) =>
    state.plans[blocked.planID]!.template.name;

PlanAttentionNotice _notice(LedgerState state, BlockedPlan blocked) {
  final plan = state.plans[blocked.planID]!;
  final actions = _actions(state, blocked);

  return PlanAttentionNotice(
    planID: blocked.planID,
    title: _title(plan.template.name, blocked),
    reason: _reason(state, plan.template, blocked),
    primaryAction: actions.primary.$1,
    primaryLabel: actions.primary.$2,
    secondaryAction: actions.secondary?.$1,
    secondaryLabel: actions.secondary?.$2,
  );
}

// MARK: - Title
String _title(String name, BlockedPlan blocked) {
  final head = '$name$_missedInfix${formatDayMonthLong(blocked.firstMissed)}';
  final further = blocked.missedCount - 1;
  if (further <= 0) return head;
  if (further == _singleExtraDateCount) return '$head$_andOneMoreDate';

  return '$head$_andPrefix$further$_moreDatesSuffix';
}

// MARK: - Reason
String _reason(LedgerState state, EntryTemplate template, BlockedPlan blocked) {
  final referenceID = blocked.referenceID;
  switch (blocked.cause) {
    case PlanBlockCause.zeroAmount:
      return _zeroAmountReason;
    case PlanBlockCause.categoryInBin:
      return _categoryReason(
        state,
        referenceID,
        _categoryInBinReasonSuffix,
        _unknownCategoryLabel,
      );
    case PlanBlockCause.categoryKindMismatch:
      return _categoryReason(
        state,
        referenceID,
        _categoryMismatchReasonSuffix,
        _unknownCategoryLabel,
      );
    case PlanBlockCause.categoryUnavailable:
      final name = _categoryName(state, referenceID);
      if (name == null) return _categoryUnavailableNoNameReason;
      return '$_categoryInBinReasonPrefix$name$_categoryUnavailableReasonSuffix';
    case PlanBlockCause.holderInBin:
      final isDestination = _isDestination(template, referenceID);
      final name = planAccountName(state, referenceID ?? '');
      return '${_holderPrefix(isDestination)}$name$_holderInBinReasonSuffix';
    case PlanBlockCause.holderUnavailable:
      return _holderUnavailableReason(state, template, referenceID);
  }
}

String _categoryReason(
  LedgerState state,
  String? categoryID,
  String suffix,
  String fallbackName,
) {
  final name = _categoryName(state, categoryID) ?? fallbackName;
  return '$_categoryInBinReasonPrefix$name$suffix';
}

String _holderUnavailableReason(
  LedgerState state,
  EntryTemplate template,
  String? referenceID,
) {
  final isDestination = _isDestination(template, referenceID);
  final name = state.sourceName(referenceID);
  if (name == null) {
    return isDestination
        ? _destinationUnavailableNoNameReason
        : _sourceUnavailableNoNameReason;
  }

  return '${_holderPrefix(isDestination)}$name$_holderUnavailableReasonSuffix';
}

bool _isDestination(EntryTemplate template, String? referenceID) =>
    referenceID != null && referenceID == template.destinationID;

String _holderPrefix(bool isDestination) =>
    isDestination ? _destinationHolderReasonPrefix : _sourceHolderReasonPrefix;

String? _categoryName(LedgerState state, String? id) =>
    id == null ? null : state.categories[id]?.name;

// MARK: - Actions
typedef _Action = (PlanAttentionAction, String);

({_Action primary, _Action? secondary}) _actions(
  LedgerState state,
  BlockedPlan blocked,
) {
  const changeCategory = (
    PlanAttentionAction.changeCategory,
    _changeCategoryLabel,
  );
  const deletePlan = (PlanAttentionAction.deletePlan, _deletePlanLabel);

  switch (blocked.cause) {
    case PlanBlockCause.zeroAmount:
    case PlanBlockCause.holderUnavailable:
      return (primary: deletePlan, secondary: null);
    case PlanBlockCause.categoryUnavailable:
    case PlanBlockCause.categoryKindMismatch:
      return (primary: changeCategory, secondary: null);
    case PlanBlockCause.categoryInBin:
      final name = _categoryName(
        state,
        blocked.restoreID ?? blocked.referenceID,
      );
      return (
        primary: _restore(name ?? _unknownCategoryLabel),
        secondary: changeCategory,
      );
    case PlanBlockCause.holderInBin:
      final name = planAccountName(
        state,
        blocked.restoreID ?? blocked.referenceID ?? '',
      );
      return (primary: _restore(name), secondary: null);
  }
}

_Action _restore(String name) =>
    (PlanAttentionAction.restore, '$_restorePrefix$name');

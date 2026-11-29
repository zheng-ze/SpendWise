import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/ui/format/date_format.dart';

// MARK: - Constants
const _saveNoticeTitle = "Couldn't save changes";
const _saveNoticeBody = 'Retrying.';
const _singlePlanTitle = 'A plan needs attention';
const _missedInfix = ' missed ';
const _sentenceEnd = '.';
const _manyPlansTitleSuffix = ' plans need attention';
const _reviewLabel = 'Review';
const _dismissLabel = 'Dismiss';
const _singlePlanCount = 1;

// MARK: - Notice
enum OverviewNoticeKind { saveRetrying, planAttention }

enum OverviewNoticeAction { reviewPlans, dismissPlans }

@immutable
class OverviewNotice {
  const OverviewNotice({
    required this.kind,
    required this.title,
    this.body,
    this.primaryAction,
    this.primaryLabel,
    this.secondaryAction,
    this.secondaryLabel,
  });

  final OverviewNoticeKind kind;
  final String title;
  final String? body;
  final OverviewNoticeAction? primaryAction;
  final String? primaryLabel;
  final OverviewNoticeAction? secondaryAction;
  final String? secondaryLabel;

  @override
  bool operator ==(Object other) =>
      other is OverviewNotice &&
      other.kind == kind &&
      other.title == title &&
      other.body == body &&
      other.primaryAction == primaryAction &&
      other.primaryLabel == primaryLabel &&
      other.secondaryAction == secondaryAction &&
      other.secondaryLabel == secondaryLabel;

  @override
  int get hashCode => Object.hash(
    kind,
    title,
    body,
    primaryAction,
    primaryLabel,
    secondaryAction,
    secondaryLabel,
  );
}

// MARK: - Dismissal key
typedef PlanNoticeKey = ({String planID, DateTime firstMissed});

PlanNoticeKey planNoticeKey(BlockedPlan blocked) =>
    (planID: blocked.planID, firstMissed: blocked.firstMissed);

// MARK: - Composers
OverviewNotice? overviewSaveNotice(SaveBannerState state) {
  if (state == SaveBannerState.clear) return null;

  return const OverviewNotice(
    kind: OverviewNoticeKind.saveRetrying,
    title: _saveNoticeTitle,
    body: _saveNoticeBody,
  );
}

OverviewNotice? overviewPlanNotice(
  LedgerState state,
  List<BlockedPlan> visible,
) {
  final known = [
    for (final item in visible)
      if (state.plans[item.planID] != null) item,
  ];
  if (known.isEmpty) return null;

  final single = known.length == _singlePlanCount;
  return OverviewNotice(
    kind: OverviewNoticeKind.planAttention,
    title: single ? _singlePlanTitle : '${known.length}$_manyPlansTitleSuffix',
    body: single ? _singlePlanBody(state, known.single) : null,
    primaryAction: OverviewNoticeAction.reviewPlans,
    primaryLabel: _reviewLabel,
    secondaryAction: OverviewNoticeAction.dismissPlans,
    secondaryLabel: _dismissLabel,
  );
}

String _singlePlanBody(LedgerState state, BlockedPlan blocked) {
  final name = state.plans[blocked.planID]!.template.name;
  final date = formatDayMonthLong(blocked.firstMissed);

  return '$name$_missedInfix$date$_sentenceEnd';
}

List<OverviewNotice> overviewNotices({
  required SaveBannerState saveState,
  required LedgerState ledgerState,
  required List<BlockedPlan> visiblePlans,
}) {
  final save = overviewSaveNotice(saveState);
  final plan = overviewPlanNotice(ledgerState, visiblePlans);

  return [?save, ?plan];
}

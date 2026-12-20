import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/ui/format/date_format.dart';

const _saveNoticeTitle = "Couldn't save changes";
const _saveNoticeBody = 'Retrying.';
const _singlePlanTitle = 'A plan needs attention';
const _missedInfix = ' missed ';
const _sentenceEnd = '.';
const _manyPlansTitleSuffix = ' plans need attention';
const _reviewLabel = 'Review';
const _dismissLabel = 'Dismiss';
const _singlePlanCount = 1;

enum OverviewNoticeKind { saveRetrying, planAttention }

enum OverviewNoticeAction { reviewPlans, dismissPlans }

class OverviewNotice extends Equatable {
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
  List<Object?> get props => [
    kind,
    title,
    body,
    primaryAction,
    primaryLabel,
    secondaryAction,
    secondaryLabel,
  ];
}

typedef PlanNoticeKey = ({String planID, DateTime firstMissed});

PlanNoticeKey planNoticeKey(BlockedPlan blocked) =>
    (planID: blocked.planID, firstMissed: blocked.firstMissed);

OverviewNotice? overviewSaveNotice(SaveBannerState state) {
  if (state == SaveBannerState.clear) return null;

  return const OverviewNotice(
    kind: OverviewNoticeKind.saveRetrying,
    title: _saveNoticeTitle,
    body: _saveNoticeBody,
  );
}

OverviewNotice? overviewPlanNotice(
  LedgerView state,
  List<BlockedPlan> visible,
) {
  final known = [
    for (final item in visible)
      if (state.plans[item.planID] case final plan?)
        (blocked: item, plan: plan),
  ];
  if (known.isEmpty) return null;

  final single = known.length == _singlePlanCount;
  return OverviewNotice(
    kind: OverviewNoticeKind.planAttention,
    title: single ? _singlePlanTitle : '${known.length}$_manyPlansTitleSuffix',
    body: switch (known) {
      [final only] => _singlePlanBody(only.blocked, only.plan),
      _ => null,
    },
    primaryAction: OverviewNoticeAction.reviewPlans,
    primaryLabel: _reviewLabel,
    secondaryAction: OverviewNoticeAction.dismissPlans,
    secondaryLabel: _dismissLabel,
  );
}

String _singlePlanBody(BlockedPlan blocked, RecurringPlan plan) {
  final name = plan.template.name;
  final date = formatDayMonthLong(blocked.firstMissed);

  return '$name$_missedInfix$date$_sentenceEnd';
}

List<OverviewNotice> overviewNotices({
  required SaveBannerState saveState,
  required LedgerView ledgerState,
  required List<BlockedPlan> visiblePlans,
}) {
  final save = overviewSaveNotice(saveState);
  final plan = overviewPlanNotice(ledgerState, visiblePlans);

  return [?save, ?plan];
}

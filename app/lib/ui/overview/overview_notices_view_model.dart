import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';

class PlanNoticeDismissalsNotifier extends Notifier<Set<PlanNoticeKey>> {
  @override
  Set<PlanNoticeKey> build() => const {};

  void dismiss(Iterable<PlanNoticeKey> keys) => state = {...state, ...keys};
}

class OverviewNoticesNotifier extends Notifier<List<OverviewNotice>> {
  @override
  List<OverviewNotice> build() {
    ref.watch(saveStateProvider);
    ref.watch(todayProvider);
    ref.watch(planNoticeDismissalsProvider);
    final ledger = ref.watch(ledgerSessionProvider)?.ledger;
    if (ledger != null) {
      ledger.addListener(_onLedgerChanged);
      ref.onDispose(() => ledger.removeListener(_onLedgerChanged));
    }
    return _compose(ledger?.state ?? LedgerState());
  }

  void _onLedgerChanged() => state = _compose(_currentLedgerState());

  LedgerView _currentLedgerState() =>
      ref.read(ledgerSessionProvider)?.ledger.state ?? LedgerState();

  List<OverviewNotice> _compose(LedgerView ledgerState) {
    final saveState = ref.read(saveStateProvider);
    final today = ref.read(todayProvider);
    final dismissed = ref.read(planNoticeDismissalsProvider);
    final visible = [
      for (final blocked in ledgerState.blockedPlans(today: today))
        if (!dismissed.contains(planNoticeKey(blocked))) blocked,
    ];

    return overviewNotices(
      saveState: saveState,
      ledgerState: ledgerState,
      visiblePlans: visible,
    );
  }
}

final planNoticeDismissalsProvider =
    NotifierProvider<PlanNoticeDismissalsNotifier, Set<PlanNoticeKey>>(
      PlanNoticeDismissalsNotifier.new,
    );

final overviewNoticesProvider =
    NotifierProvider.autoDispose<OverviewNoticesNotifier, List<OverviewNotice>>(
      OverviewNoticesNotifier.new,
    );

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';

class PlanNoticeDismissalsNotifier extends Notifier<Set<PlanNoticeKey>> {
  @override
  Set<PlanNoticeKey> build() => const {};

  void dismiss(Iterable<PlanNoticeKey> keys) => state = {...state, ...keys};
}

class OverviewNoticesNotifier extends Notifier<List<OverviewNotice>> {
  @override
  List<OverviewNotice> build() {
    final saveState = ref.watch(saveStateProvider);
    final today = ref.watch(todayProvider);
    final dismissed = ref.watch(planNoticeDismissalsProvider);
    final ledger = ref.watch(ledgerSessionProvider)?.ledger;
    if (ledger != null) {
      ledger.addListener(_onLedgerChanged);
      ref.onDispose(() => ledger.removeListener(_onLedgerChanged));
    }
    return _compose(
      ledgerState: ledger?.state ?? LedgerState(),
      saveState: saveState,
      today: today,
      dismissed: dismissed,
    );
  }

  void _onLedgerChanged() {
    state = _compose(
      ledgerState:
          ref.read(ledgerSessionProvider)?.ledger.state ?? LedgerState(),
      saveState: ref.read(saveStateProvider),
      today: ref.read(todayProvider),
      dismissed: ref.read(planNoticeDismissalsProvider),
    );
  }

  List<OverviewNotice> _compose({
    required LedgerView ledgerState,
    required SaveBannerState saveState,
    required DateTime today,
    required Set<PlanNoticeKey> dismissed,
  }) {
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

final NotifierProvider<PlanNoticeDismissalsNotifier, Set<PlanNoticeKey>>
planNoticeDismissalsProvider =
    NotifierProvider.autoDispose<
      PlanNoticeDismissalsNotifier,
      Set<PlanNoticeKey>
    >(PlanNoticeDismissalsNotifier.new);

final NotifierProvider<OverviewNoticesNotifier, List<OverviewNotice>>
overviewNoticesProvider =
    NotifierProvider.autoDispose<OverviewNoticesNotifier, List<OverviewNotice>>(
      OverviewNoticesNotifier.new,
    );

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';
import 'package:spendwise/ui/common/base/ledger_backed_notifier.dart';

// MARK: - NetWorthTrendNotifier
class NetWorthTrendNotifier extends AsyncNotifier<NetWorthTrendTileView?>
    with LedgerBackedNotifier<NetWorthTrendTileView?> {
  @override
  NetWorthTrendTileView? build() {
    final today = ref.watch(todayProvider);
    final series = analysisQueries.readNetWorthSeries().value;
    return netWorthTrendTile(series: series, today: today);
  }
}

// MARK: - Provider
final netWorthTrendViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      NetWorthTrendNotifier,
      NetWorthTrendTileView?
    >(NetWorthTrendNotifier.new, retry: (_, _) => null);

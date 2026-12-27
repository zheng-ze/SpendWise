import 'package:analysis/queries/net_worth_series_query.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';

class NetWorthTrendNotifier extends AsyncNotifier<NetWorthTrendTileView?>
    with LedgerBackedNotifier<NetWorthTrendTileView?> {
  @override
  NetWorthTrendTileView? build() {
    ref.watch(analysisQueriesProvider);
    final today = ref.watch(todayProvider);
    final series = analysisQueries.read(const NetWorthSeriesQuery()).value;
    return netWorthTrendTile(series: series, today: today);
  }
}

final AsyncNotifierProvider<NetWorthTrendNotifier, NetWorthTrendTileView?>
netWorthTrendViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      NetWorthTrendNotifier,
      NetWorthTrendTileView?
    >(NetWorthTrendNotifier.new, retry: (_, _) => null);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/queries/net_worth_series_query.dart';
import 'package:spendwise/ui/accounts/net_worth_trend/net_worth_trend_mapping.dart';

// MARK: - NetWorthTrendNotifier
class NetWorthTrendNotifier extends AsyncNotifier<NetWorthTrendTileView?>
    with LedgerBackedNotifier<NetWorthTrendTileView?> {
  @override
  NetWorthTrendTileView? build() {
    final today = ref.watch(todayProvider);
    final series = analysisQueries.read(const NetWorthSeriesQuery()).value;
    return netWorthTrendTile(series: series, today: today);
  }
}

// MARK: - Provider
final netWorthTrendViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      NetWorthTrendNotifier,
      NetWorthTrendTileView?
    >(NetWorthTrendNotifier.new, retry: (_, _) => null);

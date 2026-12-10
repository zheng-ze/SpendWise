import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/transactions/history_month_tiles_section.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

void main() {
  group('historyMonthTilesBodyOf', () {
    test('passes a value body through', () {
      const body = HistoryMonthTilesHidden();
      const state = HistoryMonthTilesViewState(body: body);

      final result = historyMonthTilesBodyOf(const AsyncData(state));

      expect(result, same(body));
    });

    test('maps an error with no value to both tiles failed', () {
      final value = AsyncError<HistoryMonthTilesViewState>(
        StateError('failed'),
        StackTrace.empty,
      );

      final result = historyMonthTilesBodyOf(value);

      expect(result, isA<HistoryMonthTilesShown>());
      final shown = result as HistoryMonthTilesShown;
      expect(shown.biggest, isA<HistoryTileFailed<dynamic>>());
      expect(shown.byAccount, isA<HistoryTileFailed<dynamic>>());
    });

    test('maps loading with no value to both tiles pending', () {
      const value = AsyncLoading<HistoryMonthTilesViewState>();

      final result = historyMonthTilesBodyOf(value);

      expect(result, isA<HistoryMonthTilesShown>());
      final shown = result as HistoryMonthTilesShown;
      expect(shown.biggest, isA<HistoryTilePending<dynamic>>());
      expect(shown.byAccount, isA<HistoryTilePending<dynamic>>());
    });
  });
}

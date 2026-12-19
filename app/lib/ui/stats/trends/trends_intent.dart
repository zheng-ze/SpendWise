import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/providers.dart';

class TrendsIntentNotifier extends Notifier<TrendsIntent> {
  @override
  TrendsIntent build() {
    final observedDays = <DateTime>[];
    ref.listen(
      todayProvider,
      (_, today) => observedDays.add(today),
      fireImmediately: true,
    );
    return TrendsIntent.initial(observedDays.first);
  }

  void setKind(CategoryKind kind, TrendsContext context) =>
      _replace(state.withKind(kind, context));

  void setMode(AnalysisPeriodMode mode, TrendsContext context) =>
      _replace(state.withMode(mode, context));

  void selectSlot(int index, TrendsContext context) =>
      _replace(state.withSlot(index, context));

  void previousPage(TrendsContext context) =>
      _replace(state.pagedPrevious(context));

  void nextPage(TrendsContext context) => _replace(state.pagedNext(context));

  void _replace(TrendsIntent next) {
    if (!identical(next, state)) state = next;
  }
}

final trendsIntentProvider =
    NotifierProvider.autoDispose<TrendsIntentNotifier, TrendsIntent>(
      TrendsIntentNotifier.new,
    );

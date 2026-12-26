import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/clock_providers.dart';

class TrendsIntentNotifier extends Notifier<TrendsIntent> {
  @override
  TrendsIntent build() {
    final firstDay = ref.listen(todayProvider, (_, _) {}).read();
    return TrendsIntent.initial(firstDay);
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

final NotifierProvider<TrendsIntentNotifier, TrendsIntent>
trendsIntentProvider =
    NotifierProvider.autoDispose<TrendsIntentNotifier, TrendsIntent>(
      TrendsIntentNotifier.new,
    );

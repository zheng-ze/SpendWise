import 'dart:async';

import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_detail_page_query.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_intent.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_projection.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';

export 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
export 'package:spendwise/ui/stats/category_detail/category_detail_body.dart';
export 'package:spendwise/ui/stats/category_detail/category_detail_projection.dart';

abstract class CategoryDetailViewModel {
  void setScope(CategoryScope scope);
  void setTrendMode(AnalysisPeriodMode mode);
  void previousTrendPage();
  void nextTrendPage();
  void selectTrendSlot(int index);
  void retry();
}

class CategoryDetailIntentNotifier extends Notifier<CategoryDetailIntent> {
  new(this._args);

  final CategoryDetailArgs _args;

  @override
  CategoryDetailIntent build() => CategoryDetailIntent.initial(_args);

  void setScope(CategoryScope scope) => _replace(state.withScope(scope));

  void setTrendMode(AnalysisPeriodMode mode, TrendsContext context) =>
      _replace(state.withMode(mode, context));

  void previousTrendPage(TrendsContext context) =>
      _replace(state.previousPage(context));

  void nextTrendPage(TrendsContext context) =>
      _replace(state.nextPage(context));

  void selectTrendSlot(int index, TrendsContext context) =>
      _replace(state.selectSlot(index, context));

  void _replace(CategoryDetailIntent next) {
    if (!identical(next, state)) state = next;
  }
}

final NotifierProviderFamily<
  CategoryDetailIntentNotifier,
  CategoryDetailIntent,
  CategoryDetailArgs
>
categoryDetailIntentProvider = NotifierProvider.autoDispose
    .family<
      CategoryDetailIntentNotifier,
      CategoryDetailIntent,
      CategoryDetailArgs
    >(CategoryDetailIntentNotifier.new);

class CategoryDetailNotifier extends AsyncNotifier<CategoryDetailViewState>
    implements CategoryDetailViewModel {
  new(this._args);

  final CategoryDetailArgs _args;

  @override
  CategoryDetailViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final ledger = ref.watch(ledgerReadsProvider);
    final intent = ref.watch(categoryDetailIntentProvider(_args));
    final today = ref.watch(todayProvider);
    if (queries == null || ledger == null) {
      return categoryDetailUnreadyState(_args, intent.scope);
    }
    final result = queries.read(
      CategoryDetailPageQuery(
        mainID: _args.mainID,
        scope: categoryDetailAnalysisScope(intent.scope),
        period: _args.initialDate,
        periodMode: _args.isYearRange
            ? AnalysisPeriodMode.year
            : AnalysisPeriodMode.month,
        trend: intent.trend,
      ),
    );
    return projectCategoryDetailPage(
      result: result,
      ledgerRevision: ledger.revision,
      ledgerState: ledger.state,
      args: _args,
      intent: intent,
      today: today,
    );
  }

  @override
  void setScope(CategoryScope scope) {
    if (!ref.mounted) return;
    ref.read(categoryDetailIntentProvider(_args).notifier).setScope(scope);
  }

  @override
  void setTrendMode(AnalysisPeriodMode mode) {
    if (!ref.mounted) return;
    ref
        .read(categoryDetailIntentProvider(_args).notifier)
        .setTrendMode(mode, _context());
  }

  @override
  void previousTrendPage() {
    if (!ref.mounted) return;
    ref
        .read(categoryDetailIntentProvider(_args).notifier)
        .previousTrendPage(_context());
  }

  @override
  void nextTrendPage() {
    if (!ref.mounted) return;
    ref
        .read(categoryDetailIntentProvider(_args).notifier)
        .nextTrendPage(_context());
  }

  @override
  void selectTrendSlot(int index) {
    if (!ref.mounted) return;
    ref
        .read(categoryDetailIntentProvider(_args).notifier)
        .selectTrendSlot(index, _context());
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    unawaited(ref.read(analysisQueriesProvider)?.retry());
  }

  TrendsContext _context() {
    final current = state.value?.trendContext;
    return current ?? TrendsContext.forToday(ref.read(todayProvider));
  }
}

final AsyncNotifierProviderFamily<
  CategoryDetailNotifier,
  CategoryDetailViewState,
  CategoryDetailArgs
>
categoryDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<
      CategoryDetailNotifier,
      CategoryDetailViewState,
      CategoryDetailArgs
    >(CategoryDetailNotifier.new);

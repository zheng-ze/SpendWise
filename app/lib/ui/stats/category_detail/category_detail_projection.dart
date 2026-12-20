import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/breakdowns/analysis_category_scope.dart';
import 'package:analysis/category_detail/category_detail_page.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_body.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_body_mapping.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_intent.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_trend_mapping.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';

class CategoryDetailViewState {
  const CategoryDetailViewState({
    required this.detailDate,
    required this.scope,
    required this.kind,
    required this.isYearRange,
    required this.subtitle,
    required this.body,
    this.trendContext,
  });

  final DateTime detailDate;
  final CategoryScope scope;
  final CategoryKind kind;
  final bool isYearRange;
  final String subtitle;
  final SectionState<CategoryDetailReadyBody> body;
  final TrendsContext? trendContext;
}

AnalysisCategoryScope categoryDetailAnalysisScope(CategoryScope scope) {
  return switch (scope) {
    AllScope() => const AllCategoryScope(),
    DirectScope() => const DirectCategoryScope(),
    SubScope(:final subID) =>
      subID == null ? const AllCategoryScope() : SubCategoryScope(subID),
  };
}

CategoryScope _presentationScope(AnalysisCategoryScope scope) {
  return switch (scope) {
    AllCategoryScope() => const AllScope(),
    DirectCategoryScope() => const DirectScope(),
    SubCategoryScope(:final subID) => SubScope(subID),
  };
}

CategoryDetailViewState categoryDetailUnreadyState(
  CategoryDetailArgs args,
  CategoryScope scope, {
  SectionState<CategoryDetailReadyBody> body = const SectionLoading(),
}) {
  final date = args.isYearRange
      ? DateTime.utc(args.initialDate.year)
      : startOfMonthUtc(args.initialDate);
  return CategoryDetailViewState(
    detailDate: date,
    scope: scope,
    kind: args.kind,
    isYearRange: args.isYearRange,
    subtitle: args.isYearRange
        ? formatYearLabel(date)
        : formatMonthNameYear(date),
    body: body,
  );
}

CategoryDetailViewState projectCategoryDetailPage({
  required AnalysisQueryResult<CategoryDetailPage> result,
  required int ledgerRevision,
  required LedgerView ledgerState,
  required CategoryDetailArgs args,
  required CategoryDetailIntent intent,
  required DateTime today,
}) {
  final unready = unreadySectionOf<CategoryDetailReadyBody>([
    result,
  ], ledgerRevision);
  final fallbackContext = TrendsContext.forToday(today);
  if (unready != null) {
    return _unreadyState(args, intent.scope, fallbackContext, unready);
  }
  final page = result.value;
  if (page == null) return _unreadyState(args, intent.scope, fallbackContext);
  final scope = _presentationScope(page.period.scope);
  if (page.today != today) {
    return _unreadyState(args, scope, page.context);
  }
  final base = categoryDetailUnreadyState(args, scope);
  final trend = mapCategoryDetailTrend(
    page: page,
    scope: scope,
    state: ledgerState,
  );
  final body = mapCategoryDetailBody(
    page.period,
    ledgerState,
    ledgerRevision,
    trend: trend,
  );
  return CategoryDetailViewState(
    detailDate: base.detailDate,
    scope: scope,
    kind: args.kind,
    isYearRange: args.isYearRange,
    subtitle: base.subtitle,
    body: SectionReady(body),
    trendContext: page.context,
  );
}

CategoryDetailViewState _unreadyState(
  CategoryDetailArgs args,
  CategoryScope scope,
  TrendsContext context, [
  SectionState<CategoryDetailReadyBody> body = const SectionLoading(),
]) {
  final base = categoryDetailUnreadyState(args, scope, body: body);
  return CategoryDetailViewState(
    detailDate: base.detailDate,
    scope: base.scope,
    kind: base.kind,
    isYearRange: base.isYearRange,
    subtitle: base.subtitle,
    body: base.body,
    trendContext: context,
  );
}

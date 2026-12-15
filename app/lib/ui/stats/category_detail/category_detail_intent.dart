import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';

@immutable
class CategoryDetailIntent {
  const CategoryDetailIntent({required this.scope, required this.trend});

  factory CategoryDetailIntent.initial(CategoryDetailArgs args) {
    final period = args.isYearRange
        ? DateTime.utc(args.initialDate.year)
        : startOfMonthUtc(args.initialDate);
    final mode = args.isYearRange
        ? AnalysisPeriodMode.year
        : AnalysisPeriodMode.month;
    final selected = args.isYearRange ? period.year : monthSerial(period);
    return CategoryDetailIntent(
      scope: const AllScope(),
      trend: TrendsIntent(
        kind: args.kind == CategoryKind.income
            ? CategoryKind.income
            : CategoryKind.expense,
        mode: mode,
        spreadEnd: selected,
        selected: selected,
        rememberedMonth: period.month,
        followsCurrent: false,
      ),
    );
  }

  final CategoryScope scope;
  final TrendsIntent trend;

  CategoryDetailIntent withScope(CategoryScope next) {
    if (_sameScope(scope, next)) return this;
    return CategoryDetailIntent(scope: next, trend: trend);
  }

  CategoryDetailIntent withMode(
    AnalysisPeriodMode mode,
    TrendsContext context,
  ) {
    final next = trend.withMode(mode, context);
    if (identical(next, trend)) return this;
    return CategoryDetailIntent(scope: scope, trend: next);
  }

  CategoryDetailIntent previousPage(TrendsContext context) =>
      _page(trend.pagedPrevious(context));

  CategoryDetailIntent nextPage(TrendsContext context) =>
      _page(trend.pagedNext(context));

  CategoryDetailIntent selectSlot(int index, TrendsContext context) {
    final next = trend.withSlot(index, context);
    if (identical(next, trend)) return this;
    return CategoryDetailIntent(scope: scope, trend: next);
  }

  CategoryDetailIntent _page(TrendsIntent next) {
    if (identical(next, trend)) return this;
    return CategoryDetailIntent(scope: scope, trend: next);
  }

  static bool _sameScope(CategoryScope first, CategoryScope second) {
    return switch ((first, second)) {
      (AllScope(), AllScope()) || (DirectScope(), DirectScope()) => true,
      (SubScope(:final subID), SubScope(subID: final otherID)) =>
        subID == otherID,
      _ => false,
    };
  }
}

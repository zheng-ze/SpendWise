import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

// MARK: - Constants
const _pagePrevious = -1;
const _pageNext = 1;

// MARK: - Intent
class TrendsIntent extends Equatable {
  const TrendsIntent({
    required this.kind,
    required this.mode,
    required this.spreadEnd,
    required this.selected,
    required this.rememberedMonth,
    required this.followsCurrent,
    this.rememberedBasis,
  });

  factory TrendsIntent.initial(DateTime today) {
    final current = monthSerial(today);
    return TrendsIntent(
      kind: CategoryKind.expense,
      mode: AnalysisPeriodMode.month,
      spreadEnd: current,
      selected: current,
      rememberedMonth: monthNumberOf(current),
      followsCurrent: true,
    );
  }

  final CategoryKind kind;
  final AnalysisPeriodMode mode;
  final int spreadEnd;
  final int selected;
  final int rememberedMonth;
  final bool followsCurrent;
  final TrendsBasis? rememberedBasis;

  TrendsBasis effective(TrendsContext context) {
    final grid = context.grid(mode);
    if (followsCurrent) {
      return grid.basis(grid.alignmentAnchor, grid.currentSelection);
    }
    return grid.basis(spreadEnd, selected);
  }

  TrendsIntent withKind(CategoryKind next, TrendsContext context) {
    if (next == kind) return this;
    return _adopting(context, kind: next, followsCurrent: followsCurrent);
  }

  TrendsIntent withMode(AnalysisPeriodMode next, TrendsContext context) {
    if (next == mode) return this;
    final basis = effective(context);
    return switch (next) {
      AnalysisPeriodMode.year => _toYear(basis, context),
      AnalysisPeriodMode.month => _toMonth(basis, context),
    };
  }

  TrendsIntent withSlot(int index, TrendsContext context) {
    final span = context.grid(mode).span;
    if (index < 0 || index >= span) return this;
    final basis = effective(context);
    final selected = basis.end - (span - 1) + index;
    return _placed(
      basis.end,
      selected,
      rememberedBasis: mode == AnalysisPeriodMode.year ? null : rememberedBasis,
    );
  }

  TrendsIntent pagedPrevious(TrendsContext context) =>
      _paged(_pagePrevious, context);

  TrendsIntent pagedNext(TrendsContext context) => _paged(_pageNext, context);

  TrendsIntent _paged(int direction, TrendsContext context) {
    final grid = context.grid(mode);
    final basis = effective(context);
    if (!grid.canPage(basis.end, direction)) return this;
    final shift = direction * grid.span;
    return _placed(
      basis.end + shift,
      basis.selected + shift,
      rememberedBasis: mode == AnalysisPeriodMode.year ? null : rememberedBasis,
    );
  }

  TrendsIntent _toYear(TrendsBasis basis, TrendsContext context) {
    final grid = context.grid(AnalysisPeriodMode.year);
    final year = yearOfMonth(basis.selected);
    final placed = grid.basis(year, year);
    return TrendsIntent(
      kind: kind,
      mode: AnalysisPeriodMode.year,
      spreadEnd: placed.end,
      selected: placed.selected,
      rememberedMonth: monthNumberOf(basis.selected),
      followsCurrent: false,
      rememberedBasis: basis,
    );
  }

  TrendsIntent _toMonth(TrendsBasis basis, TrendsContext context) {
    final saved = rememberedBasis;
    final grid = context.grid(AnalysisPeriodMode.month);
    if (saved != null) {
      final placed = grid.basis(saved.end, saved.selected);
      return TrendsIntent(
        kind: kind,
        mode: AnalysisPeriodMode.month,
        spreadEnd: placed.end,
        selected: placed.selected,
        rememberedMonth: monthNumberOf(placed.selected),
        followsCurrent: false,
      );
    }
    final month = basis.selected * monthsPerYear + rememberedMonth - 1;
    final placed = grid.basis(month, month);
    return TrendsIntent(
      kind: kind,
      mode: AnalysisPeriodMode.month,
      spreadEnd: placed.end,
      selected: placed.selected,
      rememberedMonth: monthNumberOf(placed.selected),
      followsCurrent: false,
    );
  }

  TrendsIntent _placed(int end, int selected, {TrendsBasis? rememberedBasis}) =>
      TrendsIntent(
        kind: kind,
        mode: mode,
        spreadEnd: end,
        selected: selected,
        rememberedMonth: mode == AnalysisPeriodMode.month
            ? monthNumberOf(selected)
            : rememberedMonth,
        followsCurrent: false,
        rememberedBasis: rememberedBasis,
      );

  TrendsIntent _adopting(
    TrendsContext context, {
    required CategoryKind kind,
    required bool followsCurrent,
  }) {
    final basis = effective(context);
    return TrendsIntent(
      kind: kind,
      mode: mode,
      spreadEnd: basis.end,
      selected: basis.selected,
      rememberedMonth: mode == AnalysisPeriodMode.month
          ? monthNumberOf(basis.selected)
          : rememberedMonth,
      followsCurrent: followsCurrent,
      rememberedBasis: rememberedBasis,
    );
  }

  @override
  List<Object?> get props => [
    kind,
    mode,
    spreadEnd,
    selected,
    rememberedMonth,
    rememberedBasis?.end,
    rememberedBasis?.selected,
    followsCurrent,
  ];
}

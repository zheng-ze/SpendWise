import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_view_model.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown_scope.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_projection.dart';

sealed class TrendsStep {
  const new();
}

final class TrendsCategoryDetailRequested extends TrendsStep {
  const new(this.args);

  final CategoryDetailArgs args;
}

enum TrendsCategoryDetailSource { selectedPeriod, wholePeriod }

@immutable
class TrendsViewState {
  const new({required this.body});

  final SectionState<TrendsBody> body;
}

abstract class TrendsViewModel {
  void setKind(CategoryKind kind);
  void setMode(AnalysisPeriodMode mode);
  void selectSlot(int index);
  void previousPage();
  void nextPage();
  void retry();
  void setBreakdownScope(TrendsBreakdownScope scope);
  void requestCategoryDetail(
    int rowIndex, {
    TrendsCategoryDetailSource source =
        TrendsCategoryDetailSource.selectedPeriod,
  });
}

class TrendsNotifier extends AsyncNotifier<TrendsViewState>
    with LedgerBackedNotifier<TrendsViewState>, StepEmitter<TrendsStep>
    implements TrendsViewModel {
  @override
  TrendsViewState build() {
    ref.watch(ledgerReadsProvider);
    final readyLedger = ledger;
    final revision = readyLedger.revision;
    final categories = Map<String, TrendsCategory>.unmodifiable({
      for (final category in readyLedger.state.categories.values)
        category.id: (
          name: category.name,
          parentID: category.parentID,
          savedHex: category.colorHex,
        ),
    });
    final preferences = ref.watch(
      displayPreferencesProvider.select(
        (value) => (
          chart: value.breakdownChart,
          level: value.breakdownLevel,
          colours: value.chartColours,
        ),
      ),
    );
    final queries = ref.watch(analysisQueriesProvider);
    if (queries == null) {
      throw StateError('$runtimeType requires analysis queries.');
    }
    final body = projectTrends(
      queries: queries,
      intent: ref.watch(trendsIntentProvider),
      today: ref.watch(todayProvider),
      ledgerRevision: revision,
      categories: categories,
      preferences: preferences,
    );
    return TrendsViewState(body: body);
  }

  @override
  void setKind(CategoryKind kind) => _intent.setKind(kind, _context());

  @override
  void setMode(AnalysisPeriodMode mode) => _intent.setMode(mode, _context());

  @override
  void selectSlot(int index) => _intent.selectSlot(index, _context());

  @override
  void previousPage() => _intent.previousPage(_context());

  @override
  void nextPage() => _intent.nextPage(_context());

  @override
  void retry() => ref.read(analysisQueriesProvider)?.retry();

  @override
  void setBreakdownScope(TrendsBreakdownScope scope) =>
      ref.read(trendsBreakdownScopeProvider.notifier).setScope(scope);

  @override
  void requestCategoryDetail(
    int rowIndex, {
    TrendsCategoryDetailSource source =
        TrendsCategoryDetailSource.selectedPeriod,
  }) {
    if (!ref.mounted) return;
    final body = switch (state) {
      AsyncData(:final value) => value.body.valueOrNull,
      AsyncError() || AsyncLoading() => null,
    };
    if (body is! TrendsReadyBody) return;
    final rows = switch (source) {
      TrendsCategoryDetailSource.selectedPeriod => body.breakdown.rows,
      TrendsCategoryDetailSource.wholePeriod => body.wholePeriod.breakdown.rows,
    };
    if (rowIndex < 0 || rowIndex >= rows.length) return;
    final target = rows[rowIndex].navigationTarget;
    if (target == null) return;
    emitStep(TrendsCategoryDetailRequested(target));
  }

  TrendsIntentNotifier get _intent => ref.read(trendsIntentProvider.notifier);

  TrendsContext _context() {
    final bounds = switch (state) {
      AsyncData(:final value) => value.body.valueOrNull?.bounds,
      AsyncError() || AsyncLoading() => null,
    };
    return TrendsContext.forToday(ref.read(todayProvider), bounds: bounds);
  }
}

final AsyncNotifierProvider<TrendsNotifier, TrendsViewState>
trendsViewModelProvider =
    AsyncNotifierProvider.autoDispose<TrendsNotifier, TrendsViewState>(
      TrendsNotifier.new,
    );

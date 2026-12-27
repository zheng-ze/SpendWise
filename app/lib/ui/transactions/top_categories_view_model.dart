import 'dart:async';

import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_breakdown_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/ledger_backed_notifier.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/categories/category_label.dart';
import 'package:spendwise/ui/format/color_hex.dart';
import 'package:spendwise/ui/symbol_map.dart';
import 'package:spendwise/ui/transactions/top_categories_view_state.dart';
import 'package:spendwise/ui/transactions/transactions_view_model.dart';

const _maximumRows = 3;

class TopCategoriesKey extends Equatable {
  const new _({required this.period, required this.mode});

  factory forHistory({
    required DateTime selectedDate,
    required TransactionsScreenMode mode,
  }) => TopCategoriesKey._(
    period: switch (mode) {
      TransactionsScreenMode.daily => startOfMonthUtc(selectedDate),
      TransactionsScreenMode.monthly => DateTime.utc(selectedDate.year),
    },
    mode: mode,
  );

  final DateTime period;
  final TransactionsScreenMode mode;

  @override
  List<Object?> get props => [period, mode];
}

abstract class TopCategoriesViewModel {
  void retry();
}

class TopCategoriesNotifier extends AsyncNotifier<TopCategoriesViewState>
    with LedgerBackedNotifier<TopCategoriesViewState>
    implements TopCategoriesViewModel {
  new(this.key);

  final TopCategoriesKey key;

  @override
  TopCategoriesViewState build() {
    final queries = ref.watch(analysisQueriesProvider);
    final currentLedger = ref.watch(ledgerReadsProvider);
    if (queries == null || currentLedger == null) return _loadingState;

    final revision = currentLedger.revision;
    final window = _windowFor(key);
    final breakdown = queries.read(
      CategoryBreakdownQuery(
        period: key.period,
        mode: _queryMode(key.mode),
        kind: CategoryKind.expense,
        level: BreakdownLevel.categories,
      ),
    );
    final register = queries.read(RegisterDaysQuery(window: window));
    final reads = [breakdown, register];
    if (readinessOf(reads, revision) == SectionReadiness.failed) {
      return _errorState;
    }
    final value = breakdown.readyValueAt(revision);
    final days = register.readyValueAt(revision);
    if (value == null || days == null) return _loadingState;

    if (!_matchesWindow(value, window)) return _errorState;
    if (days.isEmpty || (value.total == Decimal.zero && value.rows.isEmpty)) {
      return _compactState;
    }

    final categories = currentLedger.state.categories;
    final rows = value.rows
        .take(_maximumRows)
        .map((row) => _projectRow(row, categories));
    return TopCategoriesViewState(
      body: TopCategoriesReadyBody(
        total: value.total,
        sourceRevision: revision,
        rows: rows.toList(growable: false),
      ),
    );
  }

  @override
  void retry() {
    if (!ref.mounted) return;
    unawaited(ref.read(analysisQueriesProvider)?.retry());
  }
}

TopCategoryRow _projectRow(
  BreakdownRow row,
  Map<String, TransactionCategory> categories,
) {
  final label = resolveCategoryLabel(row.bucketID, categories);
  final savedHex = label.savedHex;
  final color = savedHex == null ? colorHexFallback : parseColorHex(savedHex);
  return TopCategoryRow(
    bucketID: row.bucketID,
    name: label.name,
    icon: symbolIcon(label.symbolName),
    color: color,
    amount: row.amount,
    sharePercent: row.sharePercent,
  );
}

bool _matchesWindow(PeriodBreakdown breakdown, DateRange window) =>
    breakdown.kind == CategoryKind.expense &&
    breakdown.level == BreakdownLevel.categories &&
    breakdown.window.start == window.start &&
    breakdown.window.end == window.end;

DateRange _windowFor(TopCategoriesKey key) => switch (key.mode) {
  TransactionsScreenMode.daily => monthWindow(key.period),
  TransactionsScreenMode.monthly => yearWindow(key.period),
};

AnalysisPeriodMode _queryMode(TransactionsScreenMode mode) => switch (mode) {
  TransactionsScreenMode.daily => AnalysisPeriodMode.month,
  TransactionsScreenMode.monthly => AnalysisPeriodMode.year,
};

const _loadingState = TopCategoriesViewState(body: TopCategoriesLoadingBody());
const _errorState = TopCategoriesViewState(body: TopCategoriesErrorBody());
const _compactState = TopCategoriesViewState(body: TopCategoriesCompactBody());

final AsyncNotifierProviderFamily<
  TopCategoriesNotifier,
  TopCategoriesViewState,
  TopCategoriesKey
>
topCategoriesViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<TopCategoriesNotifier, TopCategoriesViewState, TopCategoriesKey>(
      TopCategoriesNotifier.new,
    );

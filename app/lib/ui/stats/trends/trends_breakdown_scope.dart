import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TrendsBreakdownScope {
  wholePeriod,
  selectedPeriod;

  String label(AnalysisPeriodMode mode) => switch (this) {
    TrendsBreakdownScope.wholePeriod => 'Whole period',
    TrendsBreakdownScope.selectedPeriod => switch (mode) {
      AnalysisPeriodMode.month => 'Selected month',
      AnalysisPeriodMode.year => 'Selected year',
    },
  };
}

class TrendsBreakdownScopeNotifier extends Notifier<TrendsBreakdownScope> {
  @override
  TrendsBreakdownScope build() => TrendsBreakdownScope.wholePeriod;

  void setScope(TrendsBreakdownScope scope) {
    if (scope == state) return;
    state = scope;
  }
}

final NotifierProvider<TrendsBreakdownScopeNotifier, TrendsBreakdownScope>
trendsBreakdownScopeProvider =
    NotifierProvider.autoDispose<
      TrendsBreakdownScopeNotifier,
      TrendsBreakdownScope
    >(TrendsBreakdownScopeNotifier.new);

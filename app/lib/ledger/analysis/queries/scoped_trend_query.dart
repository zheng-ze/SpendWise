import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ledger/analysis/breakdowns/scoped_trend.dart';

class ScopedTrendQuery extends ItemsQuery<ScopedTrend> {
  ScopedTrendQuery({
    required DateTime period,
    required this.mode,
    required this.kind,
    required String? mainBucketID,
    required this.scope,
  }) : period = scopedTrendAnchor(startOfDayUtc(period), mode),
       mainBucketID = normalizedOptionalID(mainBucketID);

  final DateTime period;

  final AnalysisPeriodMode mode;

  final CategoryKind kind;

  final String? mainBucketID;

  final AnalysisCategoryScope scope;

  @override
  ScopedTrend evaluate(ItemsInput input) {
    return scopedTrend(
      mainBucketID: mainBucketID,
      scope: scope,
      kind: kind,
      period: period,
      mode: mode,
      today: input.today,
      state: input.ledger,
      items: input.items,
    );
  }

  @override
  List<Object?> get props => [period, mode, kind, mainBucketID, scope];
}

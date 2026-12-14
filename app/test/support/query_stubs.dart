import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis_queries.dart';

typedef QueryStub<Q extends AnalysisQuery<R>, R> =
    AnalysisQueryResult<R> Function(
      Q query,
      AnalysisQueryResult<R> Function() real,
    );

typedef _AnyStub = Object Function(Object query, Object Function() real);

mixin QueryStubs on AnalysisQueries {
  final Map<Type, _AnyStub> _stubs = {};

  void stub<Q extends AnalysisQuery<R>, R>(QueryStub<Q, R> handler) {
    _stubs[Q] = (query, real) {
      return handler(query as Q, () => real() as AnalysisQueryResult<R>);
    };
  }

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final handler = _stubs[query.runtimeType];
    if (handler == null) return super.read(query);
    return handler(query, () => super.read(query)) as AnalysisQueryResult<T>;
  }
}

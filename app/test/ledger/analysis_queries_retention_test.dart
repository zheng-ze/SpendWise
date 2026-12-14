import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/period_query.dart';
import 'package:spendwise/ledger/analysis/queries/search_query.dart';
import 'package:spendwise/ledger/analysis_queries.dart';

import 'analysis_test_support.dart';

const _retentionCap = 256;
const _overflowCount = 10;

void _readSearches(AnalysisQueries queries, Iterable<int> range) {
  for (final i in range) {
    queries.read(SearchQuery(query: 'q$i'));
  }
}

void main() {
  test('readingMoreThanTheCapEvictsTheOldestIdentity', () {
    final h = setupAnalysis();
    final oldest = h.queries.read(SearchQuery(query: 'q0'));
    _readSearches(h.queries, Iterable.generate(_retentionCap + _overflowCount));

    expect(
      identical(h.queries.read(SearchQuery(query: 'q0')), oldest),
      isFalse,
    );
  });

  test('aRecentlyReadIdentitySurvivesWhileTheOldestIsEvicted', () {
    final h = setupAnalysis();
    final first = h.queries.read(SearchQuery(query: 'q0'));
    final second = h.queries.read(SearchQuery(query: 'q1'));
    _readSearches(
      h.queries,
      Iterable.generate(_retentionCap - 2, (i) => i + 2),
    );
    h.queries.read(SearchQuery(query: 'q0'));
    h.queries.read(SearchQuery(query: 'extra'));

    expect(identical(h.queries.read(SearchQuery(query: 'q0')), first), isTrue);
    expect(
      identical(h.queries.read(SearchQuery(query: 'q1')), second),
      isFalse,
    );
  });

  test('readingTwentyIdentitiesTwiceInTheSameOrderNeverThrashes', () {
    final h = setupAnalysis();
    final first = [
      for (var i = 0; i < 20; i++) h.queries.read(SearchQuery(query: 'q$i')),
    ];
    final second = [
      for (var i = 0; i < 20; i++) h.queries.read(SearchQuery(query: 'q$i')),
    ];

    for (var i = 0; i < 20; i++) {
      expect(identical(second[i], first[i]), isTrue, reason: 'q$i');
    }
  });

  test('readingExactlyTheCapDistinctIdentitiesEvictsNothing', () {
    final h = setupAnalysis();
    final first = [
      for (var i = 0; i < _retentionCap; i++)
        h.queries.read(SearchQuery(query: 'q$i')),
    ];

    for (var i = 0; i < _retentionCap; i++) {
      expect(
        identical(h.queries.read(SearchQuery(query: 'q$i')), first[i]),
        isTrue,
        reason: 'q$i',
      );
    }
  });

  test('stalePreviousValueSurvivesALedgerChangeWithinTheCap', () async {
    final h = setupAnalysis();
    final window = DateRange(
      DateTime.utc(2027, 5, 1),
      DateTime.utc(2027, 6, 1),
    );
    await settle(h.runner, h.ledger);
    final ready = h.queries.read(PeriodQuery(window: window));
    expect(ready.state, AnalysisQueryState.ready);
    _readSearches(h.queries, Iterable.generate(_retentionCap - 1));

    h.ledger.commands.addAccount(
      Account(id: testId(1), name: 'Cash', type: AccountType.checking),
    );
    final stale = h.queries.read(PeriodQuery(window: window));

    expect(stale.state, AnalysisQueryState.loading);
    expect(stale.value, same(ready.value));
    expect(stale.sourceRevision, ready.sourceRevision);
  });
}

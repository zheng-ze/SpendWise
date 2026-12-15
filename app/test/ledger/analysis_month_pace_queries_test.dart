import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/queries/month_pace_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

import 'analysis_pace_fixture.dart';
import 'analysis_test_support.dart';

Decimal _d(String value) => Decimal.parse(value);

Future<void> _loadFixture(Ledger ledger, ManualRunner runner) async {
  addPaceHistoryToLedger(ledger);
  await settle(runner, ledger);
}

void main() {
  group('MonthPaceQuery', () {
    test('the seed at its pinned day has spend and no usual yet', () async {
      final queries = await setupSeededAnalysis(today: paceToday);

      final result = queries.read(const MonthPaceQuery());

      expect(result.state, AnalysisQueryState.ready);
      expect(result.value?.spentSoFar, _d('167.40'));
      expect(result.value?.usual, isNull);
      expect(result.value?.completeMonthCount, 2);
    });

    test(
      'a pending revision keeps the prior value until items catch up',
      () async {
        final setup = setupAnalysis(today: paceToday);
        await _loadFixture(setup.ledger, setup.runner);
        final before = setup.queries.read(const MonthPaceQuery()).value;

        setup.ledger.commands.addEntry(
          Entry(
            id: testId(900),
            amount: _d('-10.00'),
            name: 'extra',
            sourceID: paceAccountID,
            categoryID: paceCategoryIDs[paceDining],
            date: paceToday,
          ),
        );
        final pending = setup.queries.read(const MonthPaceQuery());
        expect(pending.state, AnalysisQueryState.loading);
        expect(pending.value, before);

        await settle(setup.runner, setup.ledger);
        final after = setup.queries.read(const MonthPaceQuery());
        expect(after.state, AnalysisQueryState.ready);
        expect(after.value?.spentSoFar, _d('177.40'));
      },
    );
  });
}

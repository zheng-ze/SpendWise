import 'package:analysis/queries/month_pace_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

LedgerState _fixtureState() {
  final state = LedgerState();
  addPaceHistory(state);
  return state;
}

void main() {
  group('MonthPaceQuery', () {
    test('the fixture through the ledger gives the AC1 figures', () {
      final pace = evaluate(
        const MonthPaceQuery(),
        _fixtureState(),
        today: paceToday,
      );

      expect(pace.completeMonthCount, 10);
      expect(pace.spentSoFar, dec('167.40'));
      expect(pace.usual!.usualMonth, dec('841.32'));
      expect(pace.usual!.usualByToday, dec('81.42'));
      expect(pace.usual!.gap, dec('85.98'));
    });
  });
}

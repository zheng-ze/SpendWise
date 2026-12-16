import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/analysis_item_list.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';
import 'package:test_support/test_support.dart';

void main() {
  final a = uuid(1);
  final may1 = DateTime.utc(2026, 5, 1);
  final may = DateRange(DateTime.utc(2026, 5, 1), DateTime.utc(2026, 6, 1));
  final april = DateRange(DateTime.utc(2026, 4, 1), may.start);

  group('AnalysisItem.date names a calendar day', () {
    AnalysisItem itemOn(DateTime date) => AnalysisItem(
      bucketID: null,
      amount: Decimal.fromInt(10),
      date: date,
      kind: CategoryKind.expense,
    );

    test('a local value keeps the day its components read', () {
      expect(itemOn(localDateTime(2026, 5, 1)).date, may1);
    });

    test('a time of day is dropped', () {
      expect(itemOn(DateTime.utc(2026, 5, 1, 23, 59, 59, 999)).date, may1);
    });
  });

  group('windows over a normalized item day', () {
    test('an entry recorded locally stays in the month it was recorded in', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addEntry(
        entry(
          amount: Decimal.fromInt(-100),
          sourceID: a,
          date: localDateTime(2026, 5, 1),
        ),
      );
      final items = analysisItems(ledger);

      expect(items.total(interval: may), Decimal.fromInt(100));
      expect(items.total(interval: april), Decimal.zero);
    });
  });
}

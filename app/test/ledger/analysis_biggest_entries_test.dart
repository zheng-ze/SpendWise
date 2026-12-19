import 'package:analysis/summaries/biggest_entries.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';

final _seedToday = DateTime.utc(2026, 10, 3);
final _octoberWindow = DateRange(
  DateTime.utc(2026, 10),
  DateTime.utc(2026, 11),
);

void main() {
  test('seedOctoberBiggestEntriesMatchTheTicketFrame', () {
    final state = LedgerState();
    buildSeed(state, today: _seedToday);

    final result = biggestEntries(ledger: state, window: _octoberWindow);

    expect(
      [for (final item in result) item.record.entry.name],
      ['Lunch at Maxwell', 'FairPrice groceries', 'Dinner with friends'],
    );
    expect(
      [for (final item in result) item.amount],
      [Decimal.parse('55'), Decimal.parse('42.5'), Decimal.parse('28.9')],
    );
    expect(
      [for (final item in result) item.record.entry.date],
      [
        DateTime.utc(2026, 10, 1),
        DateTime.utc(2026, 10, 3),
        DateTime.utc(2026, 10, 2),
      ],
    );
    expect(
      [for (final item in result) item.record.category?.name],
      ['Dining', 'Supermarket', 'Dining'],
    );
    expect(
      [for (final item in result) item.record.sourceName],
      ['Amex Card', 'Amex Card', 'Amex Card'],
    );
  });
}

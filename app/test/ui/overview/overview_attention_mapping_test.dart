import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

const _accountID = 'a0000000-0000-4000-8000-00000000000b';

Entry _entry(int number, {String name = 'Lunch', DateTime? date}) => Entry(
  id: 'e0000000-0000-4000-8000-${number.toString().padLeft(12, '0')}',
  date: date ?? DateTime.utc(2026, 10, 2),
  amount: Decimal.fromInt(-10),
  name: name,
  sourceID: _accountID,
);

LedgerState _ledger(List<Entry> entries) {
  final ledger = LedgerState(
    moneySources: {
      _accountID: MoneySource.account(
        Account(id: _accountID, name: 'Checking', type: AccountType.checking),
      ),
    },
  );
  entries.forEach(ledger.addEntry);
  return ledger;
}

OverviewAttention? _map(LedgerState ledger) =>
    overviewAttention(ledger.attentionItems(), ledger);

List<OverviewEntryRow> _rows(List<Entry> entries) =>
    _map(_ledger(entries))!.rows;

void main() {
  test('is null when nothing needs attention', () {
    expect(_map(_ledger([])), isNull);
  });

  test('labels one item in the singular', () {
    final attention = _map(_ledger([_entry(1)]))!;

    expect(attention.countLabel, overviewAttentionOneItem);
  });

  test('labels several items with their total count', () {
    final entries = [for (var i = 1; i <= 5; i++) _entry(i)];

    final attention = _map(_ledger(entries))!;

    expect(attention.countLabel, '5$overviewAttentionItemsSuffix');
  });

  test('shows at most the row limit, oldest first, and counts them all', () {
    final entries = [
      for (var i = 1; i <= overviewAttentionRowLimit + 2; i++)
        _entry(i, date: DateTime.utc(2026, 10, i)),
    ];

    final attention = _map(_ledger(entries.reversed.toList()))!;

    expect(attention.rows.map((row) => row.entryId), [
      for (final entry in entries.take(overviewAttentionRowLimit)) entry.id,
    ]);
    expect(
      attention.countLabel,
      '${entries.length}$overviewAttentionItemsSuffix',
    );
  });

  test('captions a row with the day and the fix', () {
    final entry = _entry(1, date: DateTime.utc(2026, 10, 2));

    final row = _rows([entry]).single;

    expect(
      row.caption,
      [
        formatDayMonthShort(entry.date),
        overviewAttentionChooseCategory,
      ].join(' / '),
    );
  });

  test('titles a row with the entry name and keeps its amount', () {
    final entry = _entry(1, name: 'NTUC FP 0210');

    final row = _rows([entry]).single;

    expect(row.title, 'NTUC FP 0210');
    expect(row.amount, entry.amount);
    expect(row.entryId, entry.id);
  });

  test('falls back to Uncategorized when the entry has no name', () {
    final row = _rows([_entry(1, name: '')]).single;

    expect(row.title, 'Uncategorized');
  });

  test('skips an item whose entry is no longer in the ledger', () {
    final ledger = _ledger([_entry(1)]);
    final items = ledger.attentionItems();
    ledger.deleteEntry(_entry(1).id);

    final attention = overviewAttention(items, ledger)!;

    expect(attention.rows, isEmpty);
  });
}

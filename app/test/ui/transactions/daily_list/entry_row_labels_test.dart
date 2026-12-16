import 'dart:ui' show Color;

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/transactions/daily_list/entry_row_labels.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

const _sourceID = 'a0000000-0000-0000-0000-000000000001';

TransactionRow _row(Entry entry) {
  return TransactionRow(
    id: entry.id,
    title: 'Food',
    note: entry.name,
    accountLine: 'Checking',
    symbolName: 'restaurant',
    color: const Color(0xFF000000),
    amount: entry.amount,
    amountKind: AmountKind.expense,
  );
}

void main() {
  test(
    'a named entry titles by its name and captions category and account',
    () {
      final entry = Entry(
        date: DateTime.utc(2026),
        amount: Decimal.parse('-5'),
        name: 'lunch',
        sourceID: _sourceID,
      );

      final labels = entryRowLabels(entry, _row(entry));

      expect(labels.title, 'lunch');
      expect(labels.caption, 'Food / Checking');
    },
  );

  test('an unnamed entry titles by its category and captions the account', () {
    final entry = Entry(
      date: DateTime.utc(2026),
      amount: Decimal.parse('-5'),
      name: '',
      sourceID: _sourceID,
    );

    final labels = entryRowLabels(entry, _row(entry));

    expect(labels.title, 'Food');
    expect(labels.caption, 'Checking');
  });
}

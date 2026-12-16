import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart';

void main() {
  Decimal dec(String value) => Decimal.parse(value);
  const sourceId = 's0000000-0000-0000-0000-000000000001';
  const categoryId = 'c0000000-0000-0000-0000-000000000001';
  const otherId = 's0000000-0000-0000-0000-000000000002';

  group('canSaveEntryForm', () {
    bool save({
      Decimal? amount,
      String name = 'Coffee',
      String? sourceId = sourceId,
      EntryFormKind kind = EntryFormKind.expense,
      String? destinationId,
      String? categoryId = categoryId,
      bool isSystemEntry = false,
    }) {
      return canSaveEntryForm(
        amount: amount,
        name: name,
        sourceId: sourceId,
        kind: kind,
        destinationId: destinationId,
        categoryId: categoryId,
        isSystemEntry: isSystemEntry,
      );
    }

    test('rejects a null amount', () {
      expect(save(amount: null), isFalse);
    });

    test('rejects a zero amount', () {
      expect(save(amount: Decimal.zero), isFalse);
    });

    test('rejects an empty name', () {
      expect(save(amount: dec('5'), name: ''), isFalse);
    });

    test('rejects a name that is only whitespace', () {
      expect(save(amount: dec('5'), name: '   '), isFalse);
    });

    test('rejects no source selected', () {
      expect(save(amount: dec('5'), sourceId: null), isFalse);
    });

    test('rejects an expense without a category', () {
      expect(save(amount: dec('5'), categoryId: null), isFalse);
    });

    test('rejects an income without a category', () {
      expect(
        save(amount: dec('5'), kind: EntryFormKind.income, categoryId: null),
        isFalse,
      );
    });

    test('accepts a transfer without a category', () {
      expect(
        save(
          amount: dec('5'),
          kind: EntryFormKind.transfer,
          destinationId: otherId,
          categoryId: null,
        ),
        isTrue,
      );
    });

    test('accepts a system entry without a category', () {
      expect(
        save(amount: dec('5'), categoryId: null, isSystemEntry: true),
        isTrue,
      );
    });

    test('still rejects a system entry with a zero amount', () {
      expect(
        save(amount: Decimal.zero, categoryId: null, isSystemEntry: true),
        isFalse,
      );
    });

    test('accepts a valid expense', () {
      expect(save(amount: dec('5')), isTrue);
    });

    test('accepts a valid income', () {
      expect(save(amount: dec('5'), kind: EntryFormKind.income), isTrue);
    });

    test('rejects a transfer with no destination', () {
      expect(save(amount: dec('5'), kind: EntryFormKind.transfer), isFalse);
    });

    test('rejects a transfer whose destination equals its source', () {
      expect(
        save(
          amount: dec('5'),
          kind: EntryFormKind.transfer,
          destinationId: sourceId,
        ),
        isFalse,
      );
    });

    test('accepts a transfer with a differing destination', () {
      expect(
        save(
          amount: dec('5'),
          kind: EntryFormKind.transfer,
          destinationId: otherId,
        ),
        isTrue,
      );
    });
  });

  group('signedEntryForSave', () {
    Entry build(
      EntryFormKind kind, {
      String? destinationId,
      String? categoryId,
    }) {
      return signedEntryForSave(
        date: DateTime.utc(2026),
        kind: kind,
        magnitude: dec('5'),
        name: 'Coffee',
        categoryId: categoryId,
        sourceId: sourceId,
        destinationId: destinationId,
        includeInAnalysis: true,
      );
    }

    test('income is stored positive', () {
      final entry = build(EntryFormKind.income, categoryId: 'c1');
      expect(entry.amount, dec('5'));
    });

    test('expense is stored negative', () {
      final entry = build(EntryFormKind.expense, categoryId: 'c1');
      expect(entry.amount, dec('-5'));
    });

    test('transfer is stored positive with a destination and no category', () {
      final entry = build(EntryFormKind.transfer, destinationId: otherId);
      expect(entry.amount, dec('5'));
      expect(entry.destinationID, otherId);
      expect(entry.categoryID, isNull);
    });

    test('transfer drops a category even if one was passed in', () {
      final entry = build(
        EntryFormKind.transfer,
        destinationId: otherId,
        categoryId: 'c1',
      );
      expect(entry.categoryID, isNull);
    });

    test('forwards a note trimmed', () {
      final entry = signedEntryForSave(
        date: DateTime.utc(2026),
        kind: EntryFormKind.expense,
        magnitude: dec('5'),
        name: 'Coffee',
        sourceId: sourceId,
        includeInAnalysis: true,
        note: '  Receipt kept ',
      );
      expect(entry.note, 'Receipt kept');
    });

    test('forwards a system kind and defaults to none', () {
      final system = signedEntryForSave(
        date: DateTime.utc(2026),
        kind: EntryFormKind.income,
        magnitude: dec('5'),
        name: 'Opening balance',
        sourceId: sourceId,
        includeInAnalysis: false,
        systemKind: SystemEntryKind.openingBalance,
      );
      expect(system.systemKind, SystemEntryKind.openingBalance);
      expect(build(EntryFormKind.expense).systemKind, isNull);
    });

    test('defaults to no note', () {
      expect(build(EntryFormKind.expense).note, isNull);
    });

    test('a whitespace-only note saves as no note', () {
      final entry = signedEntryForSave(
        date: DateTime.utc(2026),
        kind: EntryFormKind.expense,
        magnitude: dec('5'),
        name: 'Coffee',
        sourceId: sourceId,
        includeInAnalysis: true,
        note: '   ',
      );
      expect(entry.note, isNull);
    });
  });

  group('entryFormKindOf', () {
    Entry entryOf(String amount, {String? destinationId}) => Entry(
      date: DateTime.utc(2026),
      amount: dec(amount),
      name: 'Item',
      categoryID: destinationId == null ? categoryId : null,
      sourceID: sourceId,
      destinationID: destinationId,
    );

    test('no entry defaults to expense', () {
      expect(entryFormKindOf(null), EntryFormKind.expense);
    });

    test('a negative amount is an expense', () {
      expect(entryFormKindOf(entryOf('-5')), EntryFormKind.expense);
    });

    test('a positive amount is income', () {
      expect(entryFormKindOf(entryOf('5')), EntryFormKind.income);
    });

    test('an entry with a destination is a transfer', () {
      final transfer = entryOf('5', destinationId: otherId);
      expect(entryFormKindOf(transfer), EntryFormKind.transfer);
    });
  });

  group('recurringPlanForSave', () {
    final anchor = DateTime.utc(2026, 3, 10);
    final entry = signedEntryForSave(
      date: DateTime.utc(2026),
      kind: EntryFormKind.expense,
      magnitude: dec('12'),
      name: 'Rent',
      categoryId: categoryId,
      sourceId: sourceId,
      includeInAnalysis: false,
      note: 'monthly',
    );

    test('copies the entry into the template', () {
      final plan = recurringPlanForSave(
        entry: entry,
        frequency: RecurrenceFrequency.monthly,
        anchor: anchor,
      );

      expect(plan.template.amount, dec('-12'));
      expect(plan.template.name, 'Rent');
      expect(plan.template.categoryID, categoryId);
      expect(plan.template.includeInAnalysis, isFalse);
      expect(plan.template.note, 'monthly');
    });

    test('anchors the plan and resolves from the day before', () {
      final plan = recurringPlanForSave(
        entry: entry,
        frequency: RecurrenceFrequency.monthly,
        anchor: anchor,
      );

      expect(plan.anchor, anchor);
      expect(plan.lastResolvedDate, DateTime.utc(2026, 3, 9));
      expect(plan.endDate, isNull);
    });

    test('keeps the end date when given', () {
      final end = DateTime.utc(2027, 3, 10);
      final plan = recurringPlanForSave(
        entry: entry,
        frequency: RecurrenceFrequency.monthly,
        anchor: anchor,
        endDate: end,
      );

      expect(plan.endDate, end);
    });
  });
}

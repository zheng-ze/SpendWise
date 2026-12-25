import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/entry/entry_draft.dart';
import 'package:spendwise/ui/transactions/entry/steps/entry_form_logic.dart';

import '../../../support/edit_entry_harness.dart';

const _checking = 'a0000000-0000-0000-0000-000000000001';
const _savings = 'a0000000-0000-0000-0000-000000000002';
const _coffee = 'c0000000-0000-0000-0000-000000000001';

final _today = DateTime.utc(2026, 3, 10);

EntryDraft _blank() => EntryDraft.forEntry(null, today: _today);

EntryDraft _filled(EntryFormKind kind) => _blank()
    .withKind(kind)
    .withAmount('5')
    .withName('Coffee')
    .withSource(_checking)
    .withDestination(kind == EntryFormKind.transfer ? _savings : null)
    .withCategory(kind == EntryFormKind.transfer ? null : _coffee);

void main() {
  group('problems', () {
    final missing = <String, (EntryDraft Function(EntryDraft), EntryProblem)>{
      'amount': ((d) => d.withAmount(''), EntryProblem.amount),
      'zero amount': ((d) => d.withAmount('0'), EntryProblem.amount),
      'name': ((d) => d.withName('  '), EntryProblem.name),
      'account': ((d) => d.withSource(null), EntryProblem.account),
    };
    for (final kind in EntryFormKind.values) {
      test('a complete ${kind.name} draft has none', () {
        expect(_filled(kind).problems, isEmpty);
        expect(_filled(kind).canSave, isTrue);
      });

      for (final MapEntry(key: field, value: edit) in missing.entries) {
        test('a ${kind.name} draft reports a missing $field', () {
          expect(edit.$1(_filled(kind)).problems, {edit.$2});
        });
      }
    }

    for (final kind in [EntryFormKind.expense, EntryFormKind.income]) {
      test('a ${kind.name} draft needs a category', () {
        final draft = _filled(kind).withCategory(null);
        expect(draft.problems, {EntryProblem.category});
      });
    }

    test('a transfer needs a destination other than its source', () {
      final transfer = _filled(EntryFormKind.transfer);
      expect(transfer.withDestination(null).problems, {
        EntryProblem.destination,
      });
      expect(transfer.withDestination(_checking).problems, {
        EntryProblem.sameAccount,
      });
    });

    test('a system entry needs no category', () {
      final draft = EntryDraft.forEntry(
        openingBalanceEntry(_checking),
        today: _today,
      );
      expect(draft.canSave, isTrue);
    });
  });

  group('transitions', () {
    test('changing kind clears the category and non-transfer destination', () {
      final transfer = _filled(EntryFormKind.transfer);
      expect(transfer.withKind(EntryFormKind.transfer).destinationId, _savings);
      expect(transfer.withKind(EntryFormKind.income).destinationId, isNull);
      expect(
        _filled(EntryFormKind.expense)
            .withKind(EntryFormKind.income)
            .categoryId,
        isNull,
      );
    });

    test('a system entry keeps its name and analysis flag', () {
      final draft = EntryDraft.forEntry(
        openingBalanceEntry(_checking),
        today: _today,
      );
      expect(draft.withName('Other'), draft);
      expect(draft.withIncludeInAnalysis(value: true), draft);
      expect(draft.canDelete, isFalse);
    });

    test('note and analysis edit a user entry', () {
      final draft = _blank().withNote('n').withIncludeInAnalysis(value: false);
      expect(draft.noteText, 'n');
      expect(draft.includeInAnalysis, isFalse);
    });

    test('a picked date is a day and drags an earlier end date along', () {
      final draft = _blank()
          .withEndDate(DateTime.utc(2026, 4))
          .withDate(DateTime.utc(2026, 6, 1, 13));
      expect(draft.date, DateTime.utc(2026, 6));
      expect(draft.endDate, DateTime.utc(2026, 6));
      expect(draft.withDate(_today).endDate, DateTime.utc(2026, 6));
    });

    test('enabling the end date fills it and disabling keeps it', () {
      final enabled = _blank().withEndDateEnabled(value: true);
      expect(enabled.endDate, _today);
      final disabled = enabled.withEndDateEnabled(value: false);
      expect(disabled.hasEndDate, isFalse);
      expect(disabled.endDate, _today);
      expect(disabled.withEndDateEnabled(value: true).endDate, _today);
    });

    test('removing the recurrence removes the end date', () {
      final recurring = _blank()
          .withRecurrence(RecurrenceFrequency.monthly)
          .withEndDate(DateTime.utc(2026, 5));
      final weekly = recurring.withRecurrence(RecurrenceFrequency.weekly);
      expect(weekly.endDate, DateTime.utc(2026, 5));
      expect(weekly.hasEndDate, isTrue);
      final once = recurring.withRecurrence(null);
      expect(once.endDate, isNull);
      expect(once.hasEndDate, isFalse);
    });

    test('a source prefill fills only an empty new entry', () {
      expect(_blank().withSourcePrefill(_checking).sourceId, _checking);
      expect(_blank().withSourcePrefill(null), _blank());
      final chosen = _blank().withSource(_savings);
      expect(chosen.withSourcePrefill(_checking), chosen);
      final editing = EntryDraft.forEntry(
        openingBalanceEntry(_checking),
        today: _today,
      );
      expect(editing.withSourcePrefill(_savings), editing);
    });

    test('a scan result replaces only what it read, plus the date', () {
      final typed = _blank().withName('Typed').withAmount('1');
      final dated = typed.withScanResult(date: DateTime.utc(2026, 1, 2));
      expect(dated.nameText, 'Typed');
      expect(dated.amountText, '1');
      expect(dated.date, DateTime.utc(2026, 1, 2));
      final read = typed.withScanResult(
        date: _today,
        name: 'Shop',
        amount: Decimal.fromInt(9),
      );
      expect(read.nameText, 'Shop');
      expect(read.parsedAmount, Decimal.fromInt(9));
    });
  });

  group('locks', () {
    test('selecting the current kind changes nothing', () {
      for (final kind in EntryFormKind.values) {
        final draft = _filled(kind);
        expect(draft.withKind(kind), draft);
      }
    });

    test('a system entry cannot become a transfer', () {
      final draft = EntryDraft.forEntry(
        openingBalanceEntry(_checking),
        today: _today,
      );
      expect(draft.withKind(EntryFormKind.transfer), draft);
      expect(draft.withKind(EntryFormKind.expense).kind, EntryFormKind.expense);
      expect(draft.canSelect(EntryFormKind.transfer), isFalse);
      expect(draft.canSelect(EntryFormKind.expense), isTrue);
      expect(_blank().canSelect(EntryFormKind.transfer), isTrue);
    });

    test('a system entry takes no category or destination', () {
      final draft = EntryDraft.forEntry(
        openingBalanceEntry(_checking),
        today: _today,
      );
      expect(draft.withCategory(_coffee), draft);
      expect(draft.withDestination(_savings), draft);
    });
  });

  group('toEntry', () {
    test('signs the amount and trims the name', () {
      final entry = _filled(EntryFormKind.expense)
          .withName(' Coffee ')
          .toEntry()!;
      expect(entry.amount, Decimal.fromInt(-5));
      expect(entry.name, 'Coffee');
      expect(entry.date, _today);
    });

    test('keeps the id and system kind of an edited entry', () {
      final opening = openingBalanceEntry(_checking);
      final entry = EntryDraft.forEntry(opening, today: _today).toEntry()!;
      expect(entry.id, opening.id);
      expect(entry.systemKind, SystemEntryKind.openingBalance);
    });

    test('is null without an amount or an account', () {
      expect(_blank().toEntry(), isNull);
      expect(_blank().withAmount('5').toEntry(), isNull);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/history_content.dart';

void main() {
  group('historyContentFor', () {
    test('an empty query shows the list when the view is list', () {
      expect(historyContentFor(HistoryView.list, ''), HistoryContent.list);
    });

    test('an empty query shows the calendar when the view is calendar', () {
      expect(
        historyContentFor(HistoryView.calendar, ''),
        HistoryContent.calendar,
      );
    });

    test('a whitespace-only query follows the list view', () {
      expect(historyContentFor(HistoryView.list, '  \t '), HistoryContent.list);
    });

    test('a whitespace-only query follows the calendar view', () {
      expect(
        historyContentFor(HistoryView.calendar, ' \n '),
        HistoryContent.calendar,
      );
    });

    test('a non-blank query during the list view shows search', () {
      expect(
        historyContentFor(HistoryView.list, 'lunch'),
        HistoryContent.search,
      );
    });

    test('a non-blank query during the calendar view shows search', () {
      expect(
        historyContentFor(HistoryView.calendar, 'lunch'),
        HistoryContent.search,
      );
    });

    test('a single non-space character counts as a non-blank query', () {
      expect(
        historyContentFor(HistoryView.calendar, ' a '),
        HistoryContent.search,
      );
    });
  });

  group('stepperEnabled', () {
    test('an empty query enables the period stepper', () {
      expect(stepperEnabled(''), isTrue);
    });

    test('a whitespace-only query enables the period stepper', () {
      expect(stepperEnabled(' \t\n '), isTrue);
    });

    test('a non-blank query disables the period stepper', () {
      expect(stepperEnabled(' lunch '), isFalse);
    });
  });

  group('summaryBandVisible', () {
    test('an empty query shows the summary band', () {
      expect(summaryBandVisible(''), isTrue);
    });

    test('a whitespace-only query shows the summary band', () {
      expect(summaryBandVisible(' \t\n '), isTrue);
    });

    test('a non-blank query hides the summary band', () {
      expect(summaryBandVisible(' lunch '), isFalse);
    });
  });
}

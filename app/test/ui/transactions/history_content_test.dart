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
}

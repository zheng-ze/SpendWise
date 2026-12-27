import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/transactions/history_content.dart';
import 'package:spendwise/ui/transactions/money_calendar_visibility.dart';

bool showsCard({
  LayoutMode mode = LayoutMode.open,
  HistoryContent content = HistoryContent.list,
  bool scoped = false,
}) {
  return showsMoneyCalendar(mode: mode, content: content, scoped: scoped);
}

void main() {
  group('showsMoneyCalendar', () {
    test('shows on open layout with an unscoped list', () {
      expect(showsCard(), isTrue);
    });

    test('shows on desktop layout with an unscoped list', () {
      expect(showsCard(mode: LayoutMode.desktop), isTrue);
    });

    test('hides on phone layout', () {
      expect(showsCard(mode: LayoutMode.phone), isFalse);
    });

    test('hides for the calendar content', () {
      expect(showsCard(content: HistoryContent.calendar), isFalse);
    });

    test('hides for the search content', () {
      expect(showsCard(content: HistoryContent.search), isFalse);
    });

    test('hides for a scoped list', () {
      expect(showsCard(scoped: true), isFalse);
    });
  });
}

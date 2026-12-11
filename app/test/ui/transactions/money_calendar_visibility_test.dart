import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/transactions/history_content.dart';
import 'package:spendwise/ui/transactions/money_calendar_visibility.dart';

bool showsCard({
  ShellLayoutMode mode = ShellLayoutMode.open,
  ShellPagePresentation presentation = ShellPagePresentation.fullPage,
  HistoryContent content = HistoryContent.list,
  bool scoped = false,
}) {
  return showsMoneyCalendar(
    mode: mode,
    presentation: presentation,
    content: content,
    scoped: scoped,
  );
}

void main() {
  group('showsMoneyCalendar', () {
    test('shows on open layout for the full page with an unscoped list', () {
      expect(showsCard(), isTrue);
    });

    test('shows on open layout beside a selected entry', () {
      expect(
        showsCard(presentation: ShellPagePresentation.singleColumn),
        isTrue,
      );
    });

    test('shows on desktop layout for the full page with an unscoped list', () {
      expect(showsCard(mode: ShellLayoutMode.desktop), isTrue);
    });

    test('hides on phone layout', () {
      expect(showsCard(mode: ShellLayoutMode.phone), isFalse);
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

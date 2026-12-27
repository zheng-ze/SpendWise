import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/transactions/history_content.dart';

bool showsMoneyCalendar({
  required LayoutMode mode,
  required HistoryContent content,
  required bool scoped,
}) {
  if (scoped) {
    return false;
  }
  final isOpenLayout = switch (mode) {
    LayoutMode.phone => false,
    LayoutMode.open => true,
    LayoutMode.desktop => true,
  };
  final isListContent = switch (content) {
    HistoryContent.list => true,
    HistoryContent.calendar => false,
    HistoryContent.search => false,
  };
  return isOpenLayout && isListContent;
}

import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/transactions/history_content.dart';

bool showsMoneyCalendar({
  required ShellLayoutMode mode,
  required ShellPagePresentation presentation,
  required HistoryContent content,
  required bool scoped,
}) {
  if (scoped) {
    return false;
  }
  final isOpenLayout = switch (mode) {
    ShellLayoutMode.phone => false,
    ShellLayoutMode.open => true,
    ShellLayoutMode.desktop => true,
  };
  final isPresented = switch (presentation) {
    ShellPagePresentation.fullPage => true,
    ShellPagePresentation.singleColumn => true,
  };
  final isListContent = switch (content) {
    HistoryContent.list => true,
    HistoryContent.calendar => false,
    HistoryContent.search => false,
  };
  return isOpenLayout && isPresented && isListContent;
}

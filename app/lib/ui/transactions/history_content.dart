enum HistoryView { list, calendar }

enum HistoryContent { list, calendar, search }

HistoryContent historyContentFor(HistoryView view, String query) {
  if (query.trim().isNotEmpty) {
    return HistoryContent.search;
  }
  return switch (view) {
    HistoryView.list => HistoryContent.list,
    HistoryView.calendar => HistoryContent.calendar,
  };
}

bool stepperEnabled(String query) {
  return query.trim().isEmpty;
}

bool summaryBandVisible(String query) {
  return query.trim().isEmpty;
}

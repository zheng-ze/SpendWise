import 'package:domain/domain.dart';

import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

const _captionSeparator = ' / ';

typedef EntryRowLabels = ({String title, String caption});

EntryRowLabels entryRowLabels(Entry entry, TransactionRow row) {
  if (entry.name.isEmpty) return (title: row.title, caption: row.accountLine);
  return (
    title: entry.name,
    caption: '${row.title}$_captionSeparator${row.accountLine}',
  );
}

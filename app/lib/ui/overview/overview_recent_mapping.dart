import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/entry_record.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_row.dart';

// MARK: - Constants
const _todayLabel = 'Today';

// MARK: - Mapping
List<OverviewEntryRow> overviewRecentRows(
  List<EntryRecord> records,
  LedgerView ledger,
  DateTime today,
) => [for (final record in records) _entryRow(record.entry, ledger, today)];

/// Whether the newest entry is dated today, from a possibly stale read.
bool overviewRecordedToday(List<EntryRecord>? records, DateTime today) =>
    records?.firstOrNull?.entry.date == today;

OverviewEntryRow _entryRow(Entry entry, LedgerView ledger, DateTime today) {
  final row = transactionRow(entry, ledger);
  final isToday = entry.date == today;
  final date = isToday ? _todayLabel : formatDayMonthShort(entry.date);
  return OverviewEntryRow(
    entryId: entry.id,
    title: row.displayTitle,
    caption: [date, row.title, row.accountLine].join(overviewCaptionSeparator),
    symbolName: row.symbolName,
    color: row.color,
    amount: row.amount,
    amountKind: row.amountKind,
  );
}

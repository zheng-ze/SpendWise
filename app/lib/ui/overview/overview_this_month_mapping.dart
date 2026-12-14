import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';
import 'package:spendwise/ledger/analysis/summaries/register.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';

// MARK: - Mapping
OverviewThisMonth overviewThisMonth(
  PeriodSummary summary,
  List<RegisterDay> monthEntries,
  DateTime monthStart,
) {
  final figures = OverviewMonthFigures(
    spent: formatSignedMoney(-summary.spent, symbol: false),
    income: formatSignedMoney(summary.income, symbol: false),
    net: formatSignedMoney(summary.net, symbol: false),
    netKind: amountKindOfSign(summary.net),
  );
  return OverviewThisMonth(
    caption: formatMonthName(monthStart),
    figures: monthEntries.isNotEmpty ? figures : null,
  );
}

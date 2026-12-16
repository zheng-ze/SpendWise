import 'package:analysis/summaries/fixed_vs_flexible.dart';
import 'package:domain/domain.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

// MARK: - Constants
const String _emptyMessage = 'No spending recorded in this period.';
const String _plannedLabel = 'Planned recurring';
const String _everydayLabel = 'Everyday spending';
const String _asideSeparator = ' - ';
const String _percentSuffix = '%';
const String _qualifier =
    'Planned recurring is spending your plans created; everyday spending is '
    'everything else.';

const int _shareDecimals = 1;
const int _tenthsPerPercent = 10;
const int _fullTenths = 1000;
const int _emptyTenths = 0;

// MARK: - Mapping
TrendsFixedVsFlexible mapFixedVsFlexible(FixedVsFlexible read) {
  final plannedShare = read.plannedSharePercent;
  final everydayShare = read.everydaySharePercent;
  if (read.total <= Decimal.zero ||
      plannedShare == null ||
      everydayShare == null) {
    return const TrendsFixedVsFlexible(
      aside: null,
      planned: null,
      everyday: null,
      qualifier: null,
      emptyMessage: _emptyMessage,
    );
  }
  final plannedTenths = _tenthsOf(plannedShare);
  final planned = TrendsSplitPart(
    label: _plannedLabel,
    amount: formatSignedMoney(read.plannedRecurring, kind: AmountKind.expense),
    share: _shareText(plannedShare),
    flexTenths: plannedTenths,
  );
  final everyday = TrendsSplitPart(
    label: _everydayLabel,
    amount: formatSignedMoney(read.everyday, kind: AmountKind.expense),
    share: _shareText(everydayShare),
    flexTenths: _fullTenths - plannedTenths,
  );
  return TrendsFixedVsFlexible(
    aside: _asideText(read),
    planned: planned,
    everyday: everyday,
    qualifier: _qualifier,
  );
}

// MARK: - Helpers
String _asideText(FixedVsFlexible read) {
  final start = formatMonthLabel(read.window.start);
  final end = formatMonthLabel(read.endMonth);
  return '$start$_asideSeparator$end';
}

int _tenthsOf(Decimal percent) {
  final tenths = (percent * Decimal.fromInt(_tenthsPerPercent)).round(scale: 0);
  if (tenths <= Decimal.fromInt(_emptyTenths)) return _emptyTenths;
  if (tenths >= Decimal.fromInt(_fullTenths)) return _fullTenths;
  final inRange = tenths.toBigInt();
  return inRange.toInt();
}

String _shareText(Decimal percent) =>
    '${formatFixedPercent(percent, fractionDigits: _shareDecimals)}$_percentSuffix';

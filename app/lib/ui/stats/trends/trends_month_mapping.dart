import 'package:analysis/summaries/month_spread.dart';
import 'package:analysis/summaries/trends_page.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_mapping.dart';
import 'package:spendwise/ui/stats/trends/trends_usual.dart';

SectionState<TrendsBody> mapMonthPage(
  TrendsMapping mapping,
  MonthTrendsPage page,
) {
  final slots = page.period.spread.slots;
  final selected = slots[page.selectedIndex];
  final first = slots.firstOrNull;
  final last = slots.lastOrNull;
  final breakdown = mapping.breakdown();
  final averageComparison = mapping.averageComparison(breakdown);
  if (first == null || last == null || averageComparison == null) {
    return const SectionFailed();
  }
  final rangeLabel = mapping.rangeLabel(
    formatMonthLabel(first.month),
    formatMonthLabel(last.month),
  );
  final period = mapping.periodRow(rangeLabel);
  final bars = _bars(slots);
  final headline = mapping.headline(
    formatMonthNameYear(selected.month),
    selected.total,
    selected.itemCount,
  );
  final usual = trendsUsual(
    page.usual,
    currentMonth: page.basis.selected == page.currentMonth,
  );
  if (page.isEmptyLedger) {
    return SectionReady(
      TrendsEmptyBody(
        period: period,
        bounds: page.bounds,
        bars: bars,
        selectedIndex: page.selectedIndex,
        headline: headline,
        usual: usual,
      ),
    );
  }
  return SectionReady(
    TrendsReadyBody(
      period: period,
      bars: bars,
      breakdown: breakdown,
      selectedIndex: page.selectedIndex,
      headline: headline,
      usual: usual,
      bounds: page.bounds,
      periodSummary: page.period,
      wholePeriod: mapping.wholePeriod(rangeLabel),
      averageComparison: averageComparison,
      tiles: mapping.readTiles(),
    ),
  );
}

List<TrendsBar> _bars(List<MonthSlot> slots) {
  return [
    for (final slot in slots)
      TrendsBar(
        label: formatMonthInitial(slot.month),
        semanticLabel: formatMonthNameYear(slot.month),
        value: chartValue(slot.total),
      ),
  ];
}

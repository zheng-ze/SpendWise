import 'package:analysis/summaries/trends_page.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_mapping.dart';

SectionState<TrendsBody> mapYearPage(
  TrendsMapping mapping,
  YearTrendsPage page,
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
  final rangeLabel = mapping.rangeLabel('${first.year}', '${last.year}');
  final period = mapping.periodRow(rangeLabel);
  if (page.isEmptyLedger) {
    return SectionReady(TrendsEmptyBody(period: period, bounds: page.bounds));
  }
  final bars = [
    for (final slot in slots)
      TrendsBar(
        label: '${slot.year}',
        semanticLabel: '${slot.year}',
        value: chartValue(slot.total),
      ),
  ];
  final headline = mapping.headline(
    '${selected.year}',
    selected.total,
    selected.itemCount,
  );
  return SectionReady(
    TrendsReadyBody(
      period: period,
      bars: bars,
      breakdown: breakdown,
      selectedIndex: page.selectedIndex,
      headline: headline,
      usual: null,
      bounds: page.bounds,
      periodSummary: page.period,
      wholePeriod: mapping.wholePeriod(rangeLabel),
      averageComparison: averageComparison,
      tiles: mapping.readTiles(),
    ),
  );
}

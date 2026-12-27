import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/sheets/sliver_tray.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_view_model.dart';
import 'package:spendwise/ui/stats/category_detail/flat_entry_sliver.dart';
import 'package:spendwise/ui/stats/trends/trends_controls.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';

const _monthlyTrendTitle = 'Monthly trend';
const _yearlyTrendTitle = 'Yearly trend';
const _emptySelectionMessage = 'No entries in this period';
const _emptySelectionPadding = EdgeInsets.symmetric(vertical: 20);

class CategoryDetailTrend extends StatelessWidget {
  const new({
    required this.trend,
    required this.viewModel,
    required this.onDeleteEntry,
    required this.onEntryOpened,
    required this.state,
    super.key,
  });

  final CategoryDetailTrendBody trend;
  final CategoryDetailViewModel viewModel;
  final ValueChanged<String> onDeleteEntry;
  final EntryOpener onEntryOpened;
  final LedgerView state;

  @override
  Widget build(BuildContext context) {
    final modeControl = TrendsModeControl(
      value: trend.mode,
      onChanged: viewModel.setTrendMode,
    );
    final periodRow = TrendsPeriodRowView(
      period: trend.period,
      onPrevious: viewModel.previousTrendPage,
      onNext: viewModel.nextTrendPage,
    );
    final chart = TrendsChart(
      bars: trend.bars,
      selectedIndex: trend.selectedIndex,
      onSelect: viewModel.selectTrendSlot,
    );
    final selection = trend.selection;
    final resultSlivers = selection == null
        ? const <Widget>[]
        : _selectionSlivers(selection);
    final slivers = <Widget>[
      SliverToBoxAdapter(child: modeControl),
      SliverToBoxAdapter(child: periodRow),
      SliverToBoxAdapter(child: chart),
      ...resultSlivers,
    ];
    final title = trend.mode == AnalysisPeriodMode.month
        ? _monthlyTrendTitle
        : _yearlyTrendTitle;
    return SliverTray(title: title, slivers: slivers);
  }

  List<Widget> _selectionSlivers(CategoryDetailTrendSelection selection) {
    final entries = selection.rows.isEmpty
        ? const SliverToBoxAdapter(
            child: Padding(
              padding: _emptySelectionPadding,
              child: Text(_emptySelectionMessage),
            ),
          )
        : FlatEntrySliver(
            rows: selection.rows,
            onDeleteEntry: onDeleteEntry,
            onEntryOpened: onEntryOpened,
            state: state,
          );
    return [
      SliverToBoxAdapter(
        child: TrendsHeadlineView(headline: selection.headline),
      ),
      entries,
    ];
  }
}

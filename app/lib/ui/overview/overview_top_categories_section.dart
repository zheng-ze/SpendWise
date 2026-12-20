import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/charts/share_bar.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/symbol_map.dart';
import 'package:spendwise/ui/theme/category_palette.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

class TopCategoriesTray extends ConsumerWidget {
  const TopCategoriesTray({
    super.key,
    required this.topCategories,
    required this.viewModel,
  });

  final SectionState<OverviewTopCategories> topCategories;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartColours = ref.watch(
      displayPreferencesProvider.select((value) => value.chartColours),
    );
    final content = switch (topCategories) {
      SectionFailed() => OverviewLoadError(
        message: overviewTopCategoriesErrorTitle,
        onRetry: viewModel.retryReads,
      ),
      SectionLoading() => const LoadingSkeleton(),
      SectionReady(:final value) => TopCategoriesContent(
        topCategories: value,
        chartColours: chartColours,
        onOpenTrends: viewModel.requestTrends,
      ),
    };
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewTopCategoriesTitle, child: content),
    );
  }
}

class TopCategoriesContent extends StatelessWidget {
  const TopCategoriesContent({
    super.key,
    required this.topCategories,
    required this.chartColours,
    required this.onOpenTrends,
  });

  final OverviewTopCategories topCategories;
  final ChartColours chartColours;
  final VoidCallback onOpenTrends;

  @override
  Widget build(BuildContext context) {
    final rows = topCategories.rows;
    final caption = OverviewEmptyCopy(topCategories.caption);
    final body = rows.isEmpty
        ? const OverviewEmptyCopy(overviewTopCategoriesEmpty)
        : TopCategoriesRows(rows: rows, chartColours: chartColours);
    final link = OverviewLinkAction(
      label: overviewTopCategoriesTrendsLink,
      onPressed: onOpenTrends,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        caption,
        const SizedBox(height: overviewTopCategoryCaptionGap),
        body,
        link,
      ],
    );
  }
}

class TopCategoriesRows extends StatelessWidget {
  const TopCategoriesRows({
    super.key,
    required this.rows,
    required this.chartColours,
  });

  final List<OverviewTopCategoryRow> rows;
  final ChartColours chartColours;

  @override
  Widget build(BuildContext context) {
    final lastIndex = rows.length - 1;
    Widget frameOf(int index, OverviewTopCategoryRow row) {
      final view = OverviewTopCategoryRowView(
        row: row,
        index: index,
        chartColours: chartColours,
      );
      return OverviewRowFrame(isLast: index == lastIndex, child: view);
    }

    final lines = [
      for (final (index, row) in rows.indexed) frameOf(index, row),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines,
    );
  }
}

class OverviewTopCategoryRowView extends StatelessWidget {
  const OverviewTopCategoryRowView({
    super.key,
    required this.row,
    required this.index,
    required this.chartColours,
  });

  final OverviewTopCategoryRow row;
  final int index;
  final ChartColours chartColours;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final barColor = CategoryPalette.resolve(
      savedHex: row.savedHex,
      rank: index,
      mode: chartColours,
      colors: colors,
    );
    final icon = Icon(
      symbolIcon(row.symbolName),
      size: overviewTopCategoryIconSize,
      color: colors.text,
    );
    final name = Expanded(
      child: Text(
        row.name,
        style: text.body,
        maxLines: userNameMaxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final amount = Padding(
      padding: const EdgeInsetsDirectional.only(start: overviewRowTrailingGap),
      child: Text(row.amount, style: text.small),
    );
    final header = Row(
      children: [
        icon,
        const SizedBox(width: overviewTopCategoryIconGap),
        name,
        amount,
      ],
    );
    final bar = ShareBar(
      ratio: row.barRatio,
      color: barColor,
      thickness: overviewTopCategoryBarHeight,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: overviewTopCategoryBarTopGap),
        bar,
      ],
    );
  }
}

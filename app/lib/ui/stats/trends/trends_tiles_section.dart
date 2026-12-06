import 'package:flutter/material.dart';

import 'package:spendwise/ui/stats/trends/trends_category_movers_card.dart';
import 'package:spendwise/ui/stats/trends/trends_day_of_week_card.dart';
import 'package:spendwise/ui/stats/trends/trends_fixed_vs_flexible_card.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_rate_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

class TrendsTilesColumn extends StatelessWidget {
  const TrendsTilesColumn({
    super.key,
    required this.tiles,
    required this.onRetry,
  });

  final TrendsTiles tiles;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final movers = TrendsCategoryMoversCard(
      tile: tiles.categoryMovers,
      onRetry: onRetry,
    );
    final fixed = TrendsFixedVsFlexibleCard(
      tile: tiles.fixedVsFlexible,
      onRetry: onRetry,
    );
    final savings = TrendsSavingsRateCard(
      tile: tiles.savingsRate,
      onRetry: onRetry,
    );
    final dayOfWeek = TrendsDayOfWeekCard(
      tile: tiles.dayOfWeek,
      onRetry: onRetry,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [movers, fixed, savings, dayOfWeek],
    );
  }
}

class TrendsTilesGrid extends StatelessWidget {
  const TrendsTilesGrid({
    super.key,
    required this.tiles,
    required this.twoColumns,
    required this.columnGap,
    required this.onRetry,
  });

  final TrendsTiles tiles;
  final bool twoColumns;
  final double columnGap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (!twoColumns) {
      return TrendsTilesColumn(tiles: tiles, onRetry: onRetry);
    }
    final movers = TrendsCategoryMoversCard(
      tile: tiles.categoryMovers,
      onRetry: onRetry,
    );
    final fixed = TrendsFixedVsFlexibleCard(
      tile: tiles.fixedVsFlexible,
      onRetry: onRetry,
    );
    final savings = TrendsSavingsRateCard(
      tile: tiles.savingsRate,
      onRetry: onRetry,
    );
    final dayOfWeek = TrendsDayOfWeekCard(
      tile: tiles.dayOfWeek,
      onRetry: onRetry,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TilePairRow(columnGap: columnGap, first: movers, second: fixed),
        _TilePairRow(columnGap: columnGap, first: savings, second: dayOfWeek),
      ],
    );
  }
}

class _TilePairRow extends StatelessWidget {
  const _TilePairRow({
    required this.columnGap,
    required this.first,
    required this.second,
  });

  final double columnGap;
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        SizedBox(width: columnGap),
        Expanded(child: second),
      ],
    );
  }
}

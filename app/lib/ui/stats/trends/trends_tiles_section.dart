import 'package:flutter/material.dart';

import 'package:spendwise/ui/stats/trends/trends_category_movers_card.dart';
import 'package:spendwise/ui/stats/trends/trends_day_of_week_card.dart';
import 'package:spendwise/ui/stats/trends/trends_fixed_vs_flexible_card.dart';
import 'package:spendwise/ui/stats/trends/trends_savings_rate_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';

List<Widget> trendsTileCards(TrendsTiles tiles, VoidCallback onRetry) => [
  TrendsCategoryMoversCard(tile: tiles.categoryMovers, onRetry: onRetry),
  TrendsFixedVsFlexibleCard(tile: tiles.fixedVsFlexible, onRetry: onRetry),
  TrendsSavingsRateCard(tile: tiles.savingsRate, onRetry: onRetry),
  TrendsDayOfWeekCard(tile: tiles.dayOfWeek, onRetry: onRetry),
];

class TrendsTilesColumn extends StatelessWidget {
  const TrendsTilesColumn({
    super.key,
    required this.tiles,
    required this.onRetry,
  });

  final TrendsTiles tiles;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: trendsTileCards(tiles, onRetry),
  );
}

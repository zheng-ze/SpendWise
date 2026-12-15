import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/overview/overview_waterfall_layout.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_breakdown_scope.dart';
import 'package:spendwise/ui/stats/trends/trends_category_averages.dart';
import 'package:spendwise/ui/stats/trends/trends_controls.dart';
import 'package:spendwise/ui/stats/trends/trends_insights_card.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';
import 'package:spendwise/ui/stats/trends/trends_shared_breakdown_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles_section.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';

const trendsOpenMinimumTwoColumnContentWidth = 640.0;
const trendsOpenControlsColumnWidth = 240.0;
const trendsOpenColumnGap = 16.0;
const _headlineCardTopGap = 12.0;
const int _twoColumnCount = 2;
const _stackedCardRowGap = 0.0;

class TrendsOpenLayout extends StatelessWidget {
  const TrendsOpenLayout({
    super.key,
    required this.body,
    required this.kind,
    required this.scope,
    required this.onKindChanged,
    required this.onModeChanged,
    required this.onScopeChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectPeriod,
    required this.onOpenCategory,
    required this.onRetry,
  });

  final TrendsReadyBody body;
  final CategoryKind kind;
  final TrendsBreakdownScope scope;
  final ValueChanged<CategoryKind> onKindChanged;
  final ValueChanged<AnalysisPeriodMode> onModeChanged;
  final ValueChanged<TrendsBreakdownScope> onScopeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectPeriod;
  final void Function(int, TrendsCategoryDetailSource) onOpenCategory;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final twoColumns =
          constraints.hasBoundedWidth &&
          constraints.maxWidth >= trendsOpenMinimumTwoColumnContentWidth;
      return _TrendsOpenContent(
        body: body,
        kind: kind,
        scope: scope,
        twoColumns: twoColumns,
        onKindChanged: onKindChanged,
        onModeChanged: onModeChanged,
        onScopeChanged: onScopeChanged,
        onPrevious: onPrevious,
        onNext: onNext,
        onSelectPeriod: onSelectPeriod,
        onOpenCategory: onOpenCategory,
        onRetry: onRetry,
      );
    },
  );
}

class _TrendsOpenContent extends StatelessWidget {
  const _TrendsOpenContent({
    required this.body,
    required this.kind,
    required this.scope,
    required this.twoColumns,
    required this.onKindChanged,
    required this.onModeChanged,
    required this.onScopeChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectPeriod,
    required this.onOpenCategory,
    required this.onRetry,
  });

  final TrendsReadyBody body;
  final CategoryKind kind;
  final TrendsBreakdownScope scope;
  final bool twoColumns;
  final ValueChanged<CategoryKind> onKindChanged;
  final ValueChanged<AnalysisPeriodMode> onModeChanged;
  final ValueChanged<TrendsBreakdownScope> onScopeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectPeriod;
  final void Function(int, TrendsCategoryDetailSource) onOpenCategory;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final topCard = _TrendsOpenTopCard(
      body: body,
      kind: kind,
      twoColumns: twoColumns,
      onKindChanged: onKindChanged,
      onModeChanged: onModeChanged,
      onPrevious: onPrevious,
      onNext: onNext,
      onSelectPeriod: onSelectPeriod,
    );
    final cards = _TrendsOpenCards(
      body: body,
      scope: scope,
      twoColumns: twoColumns,
      onScopeChanged: onScopeChanged,
      onOpenCategory: onOpenCategory,
      onRetry: onRetry,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [topCard, cards],
    );
  }
}

class _TrendsOpenTopCard extends StatelessWidget {
  const _TrendsOpenTopCard({
    required this.body,
    required this.kind,
    required this.twoColumns,
    required this.onKindChanged,
    required this.onModeChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectPeriod,
  });

  final TrendsReadyBody body;
  final CategoryKind kind;
  final bool twoColumns;
  final ValueChanged<CategoryKind> onKindChanged;
  final ValueChanged<AnalysisPeriodMode> onModeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onSelectPeriod;

  @override
  Widget build(BuildContext context) {
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrendsKindControl(value: kind, onChanged: onKindChanged),
        TrendsModeControl(value: body.breakdown.mode, onChanged: onModeChanged),
        TrendsPeriodRowView(
          period: body.period,
          onPrevious: onPrevious,
          onNext: onNext,
        ),
      ],
    );
    final chart = TrendsChart(
      bars: body.bars,
      selectedIndex: body.selectedIndex,
      onSelect: onSelectPeriod,
    );
    final topContent = twoColumns
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: trendsOpenControlsColumnWidth, child: controls),
              const SizedBox(width: trendsOpenColumnGap),
              Expanded(child: chart),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [controls, chart],
          );
    return TrendsCard(children: [topContent]);
  }
}

class _TrendsOpenCards extends StatelessWidget {
  const _TrendsOpenCards({
    required this.body,
    required this.scope,
    required this.twoColumns,
    required this.onScopeChanged,
    required this.onOpenCategory,
    required this.onRetry,
  });

  final TrendsReadyBody body;
  final TrendsBreakdownScope scope;
  final bool twoColumns;
  final ValueChanged<TrendsBreakdownScope> onScopeChanged;
  final void Function(int, TrendsCategoryDetailSource) onOpenCategory;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final breakdown = TrendsSharedBreakdownCard(
      body: body,
      scope: scope,
      onScopeChanged: onScopeChanged,
      onOpenCategory: onOpenCategory,
    );
    final insights = TrendsInsightsCard(insights: body.wholePeriod.insights);
    final headline = _TrendsHeadlineCard(body: body);
    final averages = TrendsCategoryAverages(
      breakdown: body.breakdown,
      averageComparison: body.averageComparison,
      amountKind: body.headline.amountKind,
      onOpenCategory: (index) =>
          onOpenCategory(index, TrendsCategoryDetailSource.selectedPeriod),
    );
    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          breakdown,
          insights,
          headline,
          averages,
          TrendsTilesColumn(tiles: body.tiles, onRetry: onRetry),
        ],
      );
    }
    return OverviewWaterfall(
      columnCount: _twoColumnCount,
      gap: trendsOpenColumnGap,
      rowGap: _stackedCardRowGap,
      children: [
        breakdown,
        headline,
        averages,
        insights,
        ...trendsTileCards(body.tiles, onRetry),
      ],
    );
  }
}

class _TrendsHeadlineCard extends StatelessWidget {
  const _TrendsHeadlineCard({required this.body});

  final TrendsReadyBody body;

  @override
  Widget build(BuildContext context) {
    final usual = body.usual;
    final card = TrendsCard(
      children: [
        TrendsHeadlineView(headline: body.headline),
        if (usual != null) TrendsUsualView(usual: usual),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: _headlineCardTopGap),
      child: card,
    );
  }
}

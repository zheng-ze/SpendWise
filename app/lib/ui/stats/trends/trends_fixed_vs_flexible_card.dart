import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _headingText = 'Fixed vs flexible';
const _errorTitle = "Couldn't load Fixed vs flexible";
const _errorBody = 'Please try again.';
const _sectionGap = 12.0;
const _barHeight = 12.0;
const _barCornerRadius = 6.0;
const _barBottomGap = 12.0;
const _columnGap = 12.0;
const _swatchSize = 8.0;
const _swatchCornerRadius = 2.0;
const _swatchLabelGap = 6.0;
const _amountTopGap = 2.0;
const _qualifierTopGap = 12.0;
const _unboundedWidth = double.infinity;

class TrendsFixedVsFlexibleCard extends StatelessWidget {
  const TrendsFixedVsFlexibleCard({
    super.key,
    required this.tile,
    required this.onRetry,
  });

  final SectionState<TrendsFixedVsFlexible> tile;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final body = switch (tile) {
      SectionLoading() => const LoadingSkeleton(),
      SectionFailed() => LoadErrorView.box(
        title: _errorTitle,
        message: _errorBody,
        onRetry: onRetry,
      ),
      SectionReady(value: final content) => _ReadyCard(content: content),
    };
    return Padding(
      padding: const EdgeInsets.only(top: _sectionGap),
      child: body,
    );
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.content});

  final TrendsFixedVsFlexible content;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final aside = content.aside;
    final asideText = aside == null
        ? null
        : Text(
            aside,
            style: context.text.caption.copyWith(color: colors.subtext),
          );
    final heading = TrayHeader(title: _headingText, trailing: asideText);
    final emptyMessage = content.emptyMessage;
    final Widget body = emptyMessage == null
        ? _SplitContent(content: content)
        : Text(
            emptyMessage,
            style: context.text.body.copyWith(color: colors.subtext),
          );
    return TrendsCard(children: [heading, body]);
  }
}

class _SplitContent extends StatelessWidget {
  const _SplitContent({required this.content});

  final TrendsFixedVsFlexible content;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final planned = content.planned;
    final everyday = content.everyday;
    final qualifier = content.qualifier;
    final qualifierText = qualifier == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: _qualifierTopGap),
            child: Text(
              qualifier,
              style: context.text.caption.copyWith(color: colors.subtext),
            ),
          );
    final bar = _SplitBar(
      segments: [
        if (planned != null)
          _BarSegment(flex: planned.flexTenths, color: colors.action),
        if (everyday != null)
          _BarSegment(flex: everyday.flexTenths, color: colors.incomplete),
      ],
    );
    final plannedColumn = planned == null
        ? null
        : Expanded(
            child: _PartColumn(part: planned, swatch: colors.action),
          );
    final everydayColumn = everyday == null
        ? null
        : Expanded(
            child: _PartColumn(part: everyday, swatch: colors.incomplete),
          );
    final columnSeparator = planned != null && everyday != null
        ? const SizedBox(width: _columnGap)
        : null;
    final columns = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [?plannedColumn, ?columnSeparator, ?everydayColumn],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [bar, columns, ?qualifierText],
    );
  }
}

class _BarSegment {
  const _BarSegment({required this.flex, required this.color});

  final int flex;
  final Color color;
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.segments});

  final List<_BarSegment> segments;

  @override
  Widget build(BuildContext context) {
    final visible = segments.where((segment) => segment.flex > 0);
    final children = [
      for (final segment in visible)
        Flexible(
          flex: segment.flex,
          child: ColoredBox(
            color: segment.color,
            child: const SizedBox(height: _barHeight, width: _unboundedWidth),
          ),
        ),
    ];
    final row = Row(children: children);
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(_barCornerRadius),
      child: row,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: _barBottomGap),
      child: clipped,
    );
  }
}

class _PartColumn extends StatelessWidget {
  const _PartColumn({required this.part, required this.swatch});

  final TrendsSplitPart part;
  final Color swatch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final key = DecoratedBox(
      decoration: BoxDecoration(
        color: swatch,
        borderRadius: BorderRadius.circular(_swatchCornerRadius),
      ),
      child: const SizedBox(width: _swatchSize, height: _swatchSize),
    );
    final label = Text(
      part.label,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final labelRow = Row(
      children: [
        key,
        const SizedBox(width: _swatchLabelGap),
        Flexible(child: label),
      ],
    );
    final amount = AmountText.formatted(
      text: part.amount,
      kind: AmountKind.expense,
      size: AmountTextSize.row,
    );
    final share = Text(
      part.share,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        labelRow,
        const SizedBox(height: _amountTopGap),
        amount,
        share,
      ],
    );
  }
}

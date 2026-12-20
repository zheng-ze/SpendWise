import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/stats/trends/trends_period_card.dart';
import 'package:spendwise/ui/stats/trends/trends_tiles.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _headingText = 'Category movers';
const _errorTitle = "Couldn't load Category movers";
const _errorBody = 'Please try again.';
const _sectionGap = 12.0;
const _rowGap = 8.0;
const _iconGap = 8.0;
const _iconSize = 18.0;
const _nameCaptionGap = 2.0;
const _amountPercentGap = 2.0;
const _qualifierGap = 4.0;

class TrendsCategoryMoversCard extends StatelessWidget {
  const TrendsCategoryMoversCard({
    super.key,
    required this.tile,
    required this.onRetry,
  });

  final SectionState<TrendsCategoryMovers> tile;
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
      SectionReady(value: final content) => _ReadyMovers(movers: content),
    };
    return Padding(
      padding: const EdgeInsets.only(top: _sectionGap),
      child: body,
    );
  }
}

class _ReadyMovers extends StatelessWidget {
  const _ReadyMovers({required this.movers});

  final TrendsCategoryMovers movers;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final aside = movers.aside;
    final asideText = aside == null
        ? null
        : Text(
            aside,
            style: context.text.caption.copyWith(color: colors.subtext),
          );
    final heading = TrayHeader(title: _headingText, trailing: asideText);
    final emptyMessage = movers.emptyMessage;
    final qualifier = movers.qualifier;
    final empty = emptyMessage == null
        ? null
        : Text(
            emptyMessage,
            style: context.text.body.copyWith(color: colors.subtext),
          );
    final rows = [for (final row in movers.rows) _MoverRowView(row: row)];
    final qualifierBlock = qualifier == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: _qualifierGap),
            child: Text(
              qualifier,
              style: context.text.caption.copyWith(color: colors.subtext),
            ),
          );
    return TrendsCard(children: [heading, ?empty, ...rows, ?qualifierBlock]);
  }
}

class _MoverRowView extends StatelessWidget {
  const _MoverRowView({required this.row});

  final TrendsMoverRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = AmountStyle.of(context, kind: row.amountKind).color;
    final icon = Icon(
      row.direction == TrendsMoverDirection.up
          ? Icons.arrow_upward
          : Icons.arrow_downward,
      size: _iconSize,
      color: tone,
    );
    final name = Text(
      row.name,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
      maxLines: userNameMaxLines,
      overflow: TextOverflow.ellipsis,
    );
    final caption = Text(
      row.caption,
      style: context.text.caption.copyWith(color: colors.subtext),
    );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        name,
        const SizedBox(height: _nameCaptionGap),
        caption,
      ],
    );
    final amount = Text(
      row.amount,
      style: context.text.body.copyWith(
        fontWeight: SpendWiseText.semibold,
        color: tone,
      ),
    );
    final percent = row.percent;
    final percentText = percent == null
        ? null
        : Text(
            percent,
            style: context.text.caption.copyWith(color: colors.subtext),
          );
    final percentBlock = percentText == null
        ? const <Widget>[]
        : <Widget>[const SizedBox(height: _amountPercentGap), percentText];
    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [amount, ...percentBlock],
    );
    final line = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        icon,
        const SizedBox(width: _iconGap),
        Expanded(child: label),
        const SizedBox(width: _iconGap),
        figures,
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: _rowGap),
      child: line,
    );
  }
}

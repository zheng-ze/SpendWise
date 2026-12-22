import 'package:material_ui/material_ui.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_forecast_track.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_status_line.dart';
import 'package:spendwise/ui/theme/category_palette.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

enum BudgetCardDensity { regular, compact }

class BudgetCard extends StatelessWidget {
  const new({
    required this.name,
    required this.amounts,
    required this.status,
    required this.marks,
    required this.overLimit,
    required this.onTap,
    required this.savedHex,
    required this.rank,
    required this.chartColours,
    super.key,
    this.allowance,
    this.forecast,
    this.density = BudgetCardDensity.regular,
  });

  final BudgetRowForecast? forecast;
  final BudgetCardDensity density;

  final BudgetAllowanceNote? allowance;

  final String? savedHex;
  final int rank;
  final ChartColours chartColours;
  final String name;
  final String amounts;
  final String status;
  final BudgetTrackMarks marks;
  final bool overLimit;
  final VoidCallback onTap;

  static const _regularPadding = EdgeInsets.symmetric(vertical: 7);
  static const _compactPadding = EdgeInsets.symmetric(vertical: 3);
  static const _compactBarHeight = 5.0;
  static const _gap = 5.0;
  static const _headerGap = 8.0;
  static const _allowanceGap = 2.0;
  static const _barHeight = 7.0;
  static const _barRadius = 4.0;
  static const double _fullWidth = double.infinity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = Text(
      name,
      style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
      maxLines: userNameMaxLines,
      overflow: TextOverflow.ellipsis,
    );
    final amount = Text(amounts, style: context.text.small);
    final labels = Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: _headerGap,
      children: [label, amount],
    );
    final header = SizedBox(width: _fullWidth, child: labels);
    final compact = density == BudgetCardDensity.compact;
    final fill = overLimit
        ? colors.expense
        : CategoryPalette.resolve(
            savedHex: savedHex,
            rank: rank,
            mode: chartColours,
            colors: colors,
          );
    final bar = BudgetForecastTrack(
      marks: marks,
      fillColor: fill,
      backgroundColor: colors.tint,
      height: compact ? _compactBarHeight : _barHeight,
      radius: _barRadius,
      forecastOver: forecast?.chipOver ?? false,
    );
    final caption = Text(
      status,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: overLimit ? colors.expense : colors.subtext),
    );
    final hasStatusLine = forecast != null || allowance != null;
    final statusLine = BudgetStatusLine(
      forecast: forecast,
      allowance: allowance,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: _gap),
        bar,
        const SizedBox(height: _gap),
        caption,
        if (hasStatusLine) ...[
          const SizedBox(height: _allowanceGap),
          statusLine,
        ],
      ],
    );
    final padding = compact ? _compactPadding : _regularPadding;
    return InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: content),
    );
  }
}

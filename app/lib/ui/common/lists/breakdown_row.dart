import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/format/amount_style.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _rowPadding = EdgeInsets.symmetric(vertical: 7);
const _rowGap = 8.0;
const _captionGap = 2.0;
const _swatchSize = 10.0;
const _swatchRadius = 3.0;
const IconData _chevron = Icons.chevron_right;
const _chevronSize = 14.0;
const _chevronPadding = EdgeInsetsDirectional.only(start: 4);

class BreakdownRow extends StatelessWidget {
  const new({
    required this.swatchColor,
    required this.name,
    required this.caption,
    required this.amount,
    required this.amountKind,
    required this.divided,
    required this.onTap,
    super.key,
  });

  final Color swatchColor;
  final String name;
  final String caption;
  final String amount;
  final AmountKind amountKind;
  final bool divided;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final swatch = Container(
      width: _swatchSize,
      height: _swatchSize,
      decoration: BoxDecoration(
        color: swatchColor,
        borderRadius: BorderRadius.circular(_swatchRadius),
      ),
    );
    final captionStyle = context.text.caption.copyWith(color: colors.subtext);
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: context.text.body.copyWith(fontWeight: SpendWiseText.semibold),
          maxLines: userNameMaxLines,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: _captionGap),
        Text(caption, style: captionStyle),
      ],
    );
    final amountText = AmountText.formatted(
      text: amount,
      kind: amountKind,
      textAlign: TextAlign.end,
    );
    final chevron = onTap == null
        ? null
        : Padding(
            padding: _chevronPadding,
            child: Icon(_chevron, size: _chevronSize, color: colors.subtext),
          );
    final content = Row(
      children: [
        swatch,
        const SizedBox(width: _rowGap),
        Expanded(child: label),
        const SizedBox(width: _rowGap),
        amountText,
        ?chevron,
      ],
    );
    final border = divided ? bottomEdgeBorder(colors) : null;
    final surface = Container(
      padding: _rowPadding,
      decoration: BoxDecoration(border: border),
      child: content,
    );
    return onTap == null ? surface : InkWell(onTap: onTap, child: surface);
  }
}

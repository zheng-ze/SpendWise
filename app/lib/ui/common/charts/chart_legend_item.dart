import 'package:flutter/material.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Constants
const _swatchLabelGap = 6.0;

// MARK: - ChartLegendItem
class ChartLegendItem extends StatelessWidget {
  const ChartLegendItem({super.key, required this.label, required this.swatch});

  final String label;
  final Widget swatch;

  @override
  Widget build(BuildContext context) {
    final style = context.text.caption.copyWith(color: context.colors.subtext);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: _swatchLabelGap),
        Text(label, style: style),
      ],
    );
  }
}

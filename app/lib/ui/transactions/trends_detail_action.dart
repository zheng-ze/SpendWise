import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/buttons/app_link_button.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Constants
const trendsDetailActionLabel = 'See more detail';

// The chevron glyph carries blank space on its right; shifting by it puts the
// visible chevron edge on the rows' right inset.
const _chevronGlyphRightInset = 5.0;

// MARK: - TrendsDetailAction
class TrendsDetailAction extends StatelessWidget {
  const TrendsDetailAction({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = AppLinkButton(
      label: trendsDetailActionLabel,
      onPressed: onPressed,
      color: context.colors.subtext,
    );

    final flush = Transform.translate(
      offset: const Offset(_chevronGlyphRightInset, 0),
      child: button,
    );

    return Align(alignment: Alignment.centerRight, child: flush);
  }
}

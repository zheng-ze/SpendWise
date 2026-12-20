import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _labelGap = 10.0;

class SavingsPocketTray extends StatelessWidget {
  const SavingsPocketTray({
    super.key,
    required this.pocket,
    required this.onChoose,
  });

  final OverviewSavingsPocket? pocket;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final current = pocket;
    final Widget content;
    if (current == null) {
      content = OverviewLinkAction(
        label: overviewSavingsPocketChooseLink,
        onPressed: onChoose,
      );
    } else {
      content = SavingsPocketContent(pocket: current, onChoose: onChoose);
    }
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(title: overviewSavingsPocketTitle, child: content),
    );
  }
}

class SavingsPocketContent extends StatelessWidget {
  const SavingsPocketContent({
    super.key,
    required this.pocket,
    required this.onChoose,
  });

  final OverviewSavingsPocket pocket;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final name = Text(
      pocket.name,
      style: text.body.copyWith(fontWeight: SpendWiseText.semibold),
      maxLines: userNameMaxLines,
      overflow: TextOverflow.ellipsis,
    );
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: name),
        const SizedBox(width: _labelGap),
        Text(pocket.balance, style: text.small),
      ],
    );
    final link = OverviewLinkAction(
      label: overviewSavingsPocketChangeLink,
      onPressed: onChoose,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const OverviewEmptyCopy(overviewSavingsPocketTargetHint),
        link,
      ],
    );
  }
}

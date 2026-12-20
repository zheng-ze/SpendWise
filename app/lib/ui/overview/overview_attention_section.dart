import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_recent_section.dart';
import 'package:spendwise/ui/overview/overview_rows.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

class AttentionTray extends StatelessWidget {
  const AttentionTray({
    super.key,
    required this.attention,
    required this.viewModel,
  });

  final OverviewAttention attention;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final rows = attention.rows;
    final rowList = Column(
      children: [
        for (final (index, row) in rows.indexed)
          OverviewRowFrame(
            isLast: index == rows.length - 1,
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => viewModel.openEntry(row.entryId),
                child: RecentEntryRowContent(row: row),
              ),
            ),
          ),
      ],
    );
    return SizedBox(
      width: overviewFullWidth,
      child: Tray(
        title: overviewAttentionTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [OverviewEmptyCopy(attention.countLabel), rowList],
        ),
      ),
    );
  }
}

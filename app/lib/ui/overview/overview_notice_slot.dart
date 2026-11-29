import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/feedback/notice_card.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_notices_view_model.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

// MARK: - OverviewNoticeSlot
class OverviewNoticeSlot extends ConsumerWidget {
  const OverviewNoticeSlot({super.key, required this.viewModel});

  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(overviewNoticesProvider);
    if (notices.isEmpty) return const SizedBox.shrink();

    final cards = [
      for (final notice in notices)
        NoticeCard(
          key: ValueKey(notice.kind),
          title: notice.title,
          body: notice.body,
          primaryAction: _action(notice.primaryAction, notice.primaryLabel),
          secondaryAction: _action(
            notice.secondaryAction,
            notice.secondaryLabel,
          ),
        ),
    ];
    const gap = SizedBox(height: overviewTrayGap);
    final spaced = [
      for (final card in cards) ...[card, gap],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced,
    );
  }

  NoticeCardAction? _action(OverviewNoticeAction? action, String? label) {
    if (action == null || label == null) return null;

    return NoticeCardAction(
      label: label,
      onPressed: () => viewModel.runNoticeAction(action),
    );
  }
}

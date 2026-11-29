import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/buttons/app_buttons.dart';
import 'package:spendwise/ui/common/feedback/async_value_view.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_notice_slot.dart';
import 'package:spendwise/ui/overview/overview_slot_grid.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - Screen

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({
    super.key,
    this.layoutMode = ShellLayoutMode.phone,
    this.presentation = ShellPagePresentation.fullPage,
  });

  final ShellLayoutMode layoutMode;
  final ShellPagePresentation presentation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(overviewViewModelProvider);
    final viewModel = ref.watch(overviewViewModelProvider.notifier);
    return AsyncValueView(
      value: asyncState,
      onRetry: () => ref.invalidate(overviewViewModelProvider),
      fullPage: true,
      data: (viewState) => _OverviewBody(
        layoutMode: layoutMode,
        presentation: presentation,
        viewState: viewState,
        viewModel: viewModel,
      ),
    );
  }
}

class _OverviewBody extends StatelessWidget {
  const _OverviewBody({
    required this.layoutMode,
    required this.presentation,
    required this.viewState,
    required this.viewModel,
  });

  final ShellLayoutMode layoutMode;
  final ShellPagePresentation presentation;
  final OverviewViewState viewState;
  final OverviewViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: overviewPagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OverviewHeader(
                day: viewState.day,
                onEditOverview: viewModel.requestEditOverview,
              ),
              OverviewNoticeSlot(viewModel: viewModel),
              OverviewSlotGrid(
                layoutMode: layoutMode,
                presentation: presentation,
                viewState: viewState,
                viewModel: viewModel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// MARK: - Header

class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader({required this.day, required this.onEditOverview});

  final DateTime day;
  final VoidCallback onEditOverview;

  static const _bottomPadding = 14.0;
  static const _dateGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final actionRow = Row(
      children: [
        const Spacer(),
        SecondaryButton(label: overviewEditAction, onPressed: onEditOverview),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: _bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          actionRow,
          Text(
            formatWeekdayDate(day),
            style: context.text.caption.copyWith(color: colors.subtext),
          ),
          const SizedBox(height: _dateGap),
          Text(overviewTitle, style: context.text.headline),
        ],
      ),
    );
  }
}

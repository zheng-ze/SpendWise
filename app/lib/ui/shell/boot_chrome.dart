import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/app_phase.dart';
import 'package:spendwise/boot/boot_controls.dart';
import 'package:spendwise/ui/common/buttons/app_buttons.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/money/money_flow.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/overview/overview_flow.dart';
import 'package:spendwise/ui/settings/settings_flow.dart';
import 'package:spendwise/ui/shell/app_shell.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/shell/shell_navigation.dart';
import 'package:spendwise/ui/shell/spendwise_wordmark.dart';
import 'package:spendwise/ui/stats/trends_route.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presenter.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';

class BootChrome extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(appPhaseProvider)) {
      Loading() => const _BootLoading(),
      Failed(:final error) => _LoadFailure(error: error),
      Ready() => AppShell(
        moneySourceId: ref.watch(activeMoneySourceProvider),
        bodies: {
          ShellDestination.overview: (_) => const _OverviewTabEntry(),
          ShellDestination.history: (_) => const _HistoryTabEntry(),
          ShellDestination.money: (_) => const MoneyFlow(),
          ShellDestination.settings: (_) => const SettingsFlow(),
        },
      ),
    };
  }
}

const _bootPagePadding = EdgeInsets.all(30);
const _bootContentGap = 14.0;
const _progressSize = 30.0;
const _progressStrokeWidth = 3.0;
const _loadingSemanticsLabel = 'Loading your data';
const _failureTitle = "Couldn't load your data";
const _failureMessage =
    'Something went wrong loading your data. Please try again.';
const double _retryWidth = double.infinity;

class _OverviewTabEntry extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ShellNavigator navigator() => ref.read(shellNavigatorProvider);

    return OverviewFlow(
      onEntryOpened: (context, entryId) => unawaited(
        openEditEntry(context: context, ref: ref, entryId: entryId),
      ),
      onHistorySelected: () => navigator().openHistory(),
      onBudgetsSelected: () => navigator().openMoney(MoneySegment.budgets),
      onPlansSelected: () => navigator().openMoney(MoneySegment.plans),
      onAddPlanSelected: () => navigator().openNewPlanEntry(),
      onTrendsSelected: () => navigator().openHistoryTrends(),
      onBudgetSelected: (budgetID) => navigator().openBudget(budgetID),
    );
  }
}

class _HistoryTabEntry extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openEntry(BuildContext context, String entryId) =>
        unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));

    return TransactionsFlow(
      trendsRouteBuilder: (onEnded) =>
          TrendsRoute(onEnded: onEnded, onEntryOpened: openEntry),
    );
  }
}

class _BootPage extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = _BootContent(child: child);

    return Scaffold(
      backgroundColor: context.colors.base,
      body: SafeArea(child: content),
    );
  }
}

class _BootContent extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padded = Padding(padding: _bootPagePadding, child: child);

    return Center(child: SingleChildScrollView(child: padded));
  }
}

class _BootLoading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final progress = CircularProgressIndicator(
      strokeWidth: _progressStrokeWidth,
      backgroundColor: colors.surface,
      color: colors.action,
      semanticsLabel: _loadingSemanticsLabel,
    );
    final sizedProgress = SizedBox(
      width: _progressSize,
      height: _progressSize,
      child: progress,
    );
    final wordmark = SpendWiseWordmark(style: context.text.headline);

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        wordmark,
        const SizedBox(height: _bootContentGap),
        sizedProgress,
      ],
    );

    return _BootPage(child: column);
  }
}

class _LoadFailure extends ConsumerWidget {
  const new({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final title = Text(
      _failureTitle,
      style: context.text.title.copyWith(
        fontWeight: SpendWiseText.semibold,
        color: colors.text,
      ),
      textAlign: TextAlign.center,
    );
    final message = Text(
      _failureMessage,
      style: theme.textTheme.bodyMedium?.merge(
        context.text.body.copyWith(color: colors.subtext),
      ),
      textAlign: TextAlign.center,
    );
    final retryButton = PrimaryButton(
      label: loadErrorRetryLabel,
      onPressed: () => ref.read(bootControlsProvider).retry(),
    );
    final retry = SizedBox(width: _retryWidth, child: retryButton);
    final wordmark = SpendWiseWordmark(style: context.text.headline);

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        wordmark,
        const SizedBox(height: _bootContentGap),
        title,
        const SizedBox(height: _bootContentGap),
        message,
        const SizedBox(height: _bootContentGap),
        retry,
      ],
    );

    return _BootPage(child: column);
  }
}

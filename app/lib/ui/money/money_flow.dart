import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/accounts/accounts_flow.dart';
import 'package:spendwise/ui/accounts/money_navigation.dart';
import 'package:spendwise/ui/budgets/budget_detail/budget_pane.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_flow.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/money/money_header.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_pane.dart';
import 'package:spendwise/ui/plans/plan_list/plans_flow.dart';
import 'package:spendwise/ui/stats/trends_route.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_presenter.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';

final Provider<GlobalKey<NavigatorState>> accountsNavigatorKeyProvider =
    Provider.autoDispose<GlobalKey<NavigatorState>>(
      (ref) => GlobalKey<NavigatorState>(),
    );

final Provider<String? Function()> activeMoneySourceProvider =
    Provider.autoDispose<String? Function()>((ref) {
      final navigatorKey = ref.watch(accountsNavigatorKeyProvider);
      return () => scopedRegisterSourceId(navigatorKey.currentState);
    });

class MoneyFlow extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final segment = ref.watch(moneySegmentProvider);
    void openEntry(BuildContext context, String entryId) =>
        unawaited(openEditEntry(context: context, ref: ref, entryId: entryId));
    final pane = switch (segment) {
      MoneySegment.budgets => ref.watch(budgetPaneProvider)?.call(openEntry),
      MoneySegment.accounts => null,
      MoneySegment.plans => ref.watch(planPaneProvider),
    };
    Widget moneyPage(PagePresentation presentation) {
      final header = MoneyHeader(segment: segment, presentation: presentation);
      final body = KeyedSubtree(
        key: ValueKey(segment),
        child: _MoneySegmentBody(
          segment: segment,
          header: header,
          onEntryOpened: openEntry,
        ),
      );
      return SafeArea(
        child: Material(color: context.colors.base, child: body),
      );
    }

    final page = PaneHost(
      pageBuilder: (_, presentation) => moneyPage(presentation),
      detail: pane?.detail,
    );
    return PopScope<Object?>(
      canPop: pane == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) pane?.close();
      },
      child: page,
    );
  }
}

class _MoneySegmentBody extends ConsumerWidget {
  const new({
    required this.segment,
    required this.header,
    required this.onEntryOpened,
  });

  final MoneySegment segment;
  final Widget header;
  final EntryOpener onEntryOpened;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    TrendsRoute trendsRoute(VoidCallback onEnded) =>
        TrendsRoute(onEnded: onEnded, onEntryOpened: onEntryOpened);
    Widget register(String title, Set<String> scopeIDs, VoidCallback onEnded) =>
        TransactionsFlow(
          initialScope: TransactionsScope(title: title, scopeIDs: scopeIDs),
          onEnded: onEnded,
          trendsRouteBuilder: trendsRoute,
        );

    return switch (segment) {
      MoneySegment.budgets => BudgetsFlow(
        header: header,
        onEntryOpened: onEntryOpened,
      ),
      MoneySegment.accounts => AccountsFlow(
        header: header,
        navigatorKey: ref.watch(accountsNavigatorKeyProvider),
        registerBuilder: register,
      ),
      MoneySegment.plans => PlansFlow(header: header),
    };
  }
}

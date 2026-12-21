import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/accounts/account_form/account_form.dart';
import 'package:spendwise/ui/accounts/accounts_screen.dart';
import 'package:spendwise/ui/accounts/accounts_view_model.dart';
import 'package:spendwise/ui/accounts/money_navigation.dart';
import 'package:spendwise/ui/accounts/source_edit/source_edit_form.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/layout/headered_page.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';
import 'package:spendwise/ui/transactions/transactions_scope.dart';

class AccountsFlow extends FlowBase<AccountsStep> {
  const AccountsFlow({super.key, super.navigatorKey, required this.header});

  final Widget header;

  @override
  ConsumerState<AccountsFlow> createState() => _AccountsFlowState();
}

class _AccountsFlowState extends FlowBaseState<AccountsStep, AccountsFlow> {
  @override
  StepSource<AccountsStep> get stepNotifier =>
      accountsViewModelProvider.notifier;

  @override
  void handleStepIn(BuildContext context, AccountsStep step) {
    switch (step) {
      case AccountFormRequested():
        unawaited(showAccountFormSheet(context: context));
      case SourceEditRequested(:final holderId):
        unawaited(
          showSourceEditFormSheet(context: context, holderID: holderId),
        );
      case AccountOpened(:final title, :final scopeIDs):
        _pushTransactions(context, title, scopeIDs);
      case AccountAloneOpened(:final title, :final scopeIDs):
        _pushTransactions(context, title, scopeIDs);
      case PocketOpened(:final title, :final scopeIDs):
        _pushTransactions(context, title, scopeIDs);
    }
  }

  void _pushTransactions(
    BuildContext context,
    String title,
    Set<String> scopeIDs,
  ) {
    final scope = TransactionsScope(title: title, scopeIDs: scopeIDs);
    final route = MoneyTransactionsRoute(
      preferredSourceId: scopeIDs.firstOrNull,
      builder: (_) => TransactionsFlow(
        initialScope: scope,
        onEnded: () => Navigator.of(context).pop(),
      ),
    );
    unawaited(pushAppRoute(context, route));
  }

  @override
  Widget buildRoot(BuildContext context) =>
      HeaderedPage(header: widget.header, body: const AccountsScreen());
}

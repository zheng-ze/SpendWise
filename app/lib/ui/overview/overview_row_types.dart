import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_list_cards.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - OverviewEntryRow
class OverviewEntryRow extends Equatable {
  const OverviewEntryRow({
    required this.entryId,
    required this.title,
    required this.caption,
    required this.symbolName,
    required this.color,
    required this.amount,
    required this.amountKind,
  });

  final String entryId;
  final String title;
  final String caption;
  final String symbolName;
  final Color color;
  final Decimal amount;
  final AmountKind amountKind;

  @override
  List<Object?> get props => [
    entryId,
    title,
    caption,
    symbolName,
    color,
    amount,
    amountKind,
  ];
}

// MARK: - OverviewUpcomingRow
class OverviewUpcomingRow extends Equatable {
  const OverviewUpcomingRow({
    required this.day,
    required this.month,
    required this.title,
    required this.caption,
    this.amount,
    this.amountKind,
  });

  final String day;
  final String month;
  final String title;
  final String caption;
  final Decimal? amount;
  final AmountKind? amountKind;

  @override
  List<Object?> get props => [day, month, title, caption, amount, amountKind];
}

// MARK: - OverviewThisMonth
class OverviewMonthFigures extends Equatable {
  const OverviewMonthFigures({
    required this.spent,
    required this.income,
    required this.net,
    required this.netKind,
  });

  final String spent;
  final String income;
  final String net;
  final AmountKind netKind;

  @override
  List<Object?> get props => [spent, income, net, netKind];
}

class OverviewThisMonth extends Equatable {
  const OverviewThisMonth({required this.caption, required this.figures});

  final String caption;
  final OverviewMonthFigures? figures;

  @override
  List<Object?> get props => [caption, figures];
}

// MARK: - OverviewBudgetWatch
class OverviewBudgetWatch extends Equatable {
  const OverviewBudgetWatch({required this.cards, required this.headline});

  final List<BudgetListCard> cards;
  final String? headline;

  @override
  List<Object?> get props => [cards, headline];
}

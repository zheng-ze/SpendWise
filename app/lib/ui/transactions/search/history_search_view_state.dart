import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/money_format.dart';

sealed class HistorySearchViewState {
  const HistorySearchViewState();
}

final class HistorySearchPending extends HistorySearchViewState with Equatable {
  const HistorySearchPending();

  @override
  List<Object?> get props => [];
}

final class HistorySearchFailed extends HistorySearchViewState with Equatable {
  const HistorySearchFailed();

  @override
  List<Object?> get props => [];
}

final class HistorySearchReady extends HistorySearchViewState with Equatable {
  HistorySearchReady(List<HistorySearchMonthGroup> groups)
    : groups = List.unmodifiable(groups);

  final List<HistorySearchMonthGroup> groups;

  @override
  List<Object?> get props => [groups];
}

class HistorySearchMonthGroup extends Equatable {
  HistorySearchMonthGroup({
    required this.monthLabel,
    required List<HistorySearchRow> rows,
    required this.income,
    required this.expense,
    required this.net,
  }) : rows = List.unmodifiable(rows);

  final String monthLabel;
  final List<HistorySearchRow> rows;
  final Decimal income;
  final Decimal expense;
  final Decimal net;

  @override
  List<Object?> get props => [monthLabel, rows, income, expense, net];
}

class HistorySearchRow extends Equatable {
  HistorySearchRow({
    required String entryId,
    required this.title,
    required this.caption,
    required this.amount,
    required this.amountKind,
  }) : entryId = normalizedID(entryId);

  final String entryId;
  final String title;
  final String caption;
  final Decimal amount;
  final AmountKind amountKind;

  @override
  List<Object?> get props => [entryId, title, caption, amount, amountKind];
}

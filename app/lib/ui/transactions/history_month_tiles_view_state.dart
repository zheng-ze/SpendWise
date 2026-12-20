import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/common/base/section_state.dart';

class HistoryMonthTilesKey extends Equatable {
  const HistoryMonthTilesKey._({required this.month});

  factory HistoryMonthTilesKey.forMonth(DateTime date) =>
      HistoryMonthTilesKey._(month: startOfMonthUtc(date));

  final DateTime month;

  @override
  List<Object?> get props => [month];
}

class HistoryMonthTilesViewState extends Equatable {
  const HistoryMonthTilesViewState({required this.body});

  final HistoryMonthTilesBody body;

  @override
  List<Object?> get props => [body];
}

sealed class HistoryMonthTilesBody {
  const HistoryMonthTilesBody();
}

final class HistoryMonthTilesHidden extends HistoryMonthTilesBody
    with Equatable {
  const HistoryMonthTilesHidden();

  @override
  List<Object?> get props => [];
}

final class HistoryMonthTilesShown extends HistoryMonthTilesBody
    with Equatable {
  const HistoryMonthTilesShown({
    required this.biggest,
    required this.byAccount,
  });

  final SectionState<List<BiggestEntryRow>> biggest;
  final SectionState<List<AccountActivityRow>> byAccount;

  @override
  List<Object?> get props => [biggest, byAccount];
}

class BiggestEntryRow extends Equatable {
  BiggestEntryRow({
    required String entryId,
    required this.date,
    required this.title,
    required this.caption,
    required this.amount,
  }) : entryId = normalizedID(entryId);

  final String entryId;
  final DateTime date;
  final String title;
  final String caption;
  final Decimal amount;

  @override
  List<Object?> get props => [entryId, date, title, caption, amount];
}

class AccountActivityRow extends Equatable {
  AccountActivityRow({
    required String accountID,
    required this.name,
    required this.spent,
    required this.income,
    required this.sharePercent,
  }) : accountID = normalizedID(accountID);

  final String accountID;
  final String name;
  final Decimal spent;
  final Decimal income;
  final Decimal sharePercent;

  @override
  List<Object?> get props => [accountID, name, spent, income, sharePercent];
}

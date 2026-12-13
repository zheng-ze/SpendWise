import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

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

  final HistoryTile<List<BiggestEntryRow>> biggest;
  final HistoryTile<List<AccountActivityRow>> byAccount;

  @override
  List<Object?> get props => [biggest, byAccount];
}

sealed class HistoryTile<T> {
  const HistoryTile();
}

final class HistoryTilePending<T> extends HistoryTile<T> with Equatable {
  const HistoryTilePending();

  @override
  List<Object?> get props => [];
}

final class HistoryTileFailed<T> extends HistoryTile<T> with Equatable {
  const HistoryTileFailed();

  @override
  List<Object?> get props => [];
}

final class HistoryTileReady<T> extends HistoryTile<T> with Equatable {
  const HistoryTileReady(this.content);

  final T content;

  @override
  List<Object?> get props => [content];
}

@immutable
class BiggestEntryRow {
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
  bool operator ==(Object other) =>
      other is BiggestEntryRow &&
      other.entryId == entryId &&
      other.date == date &&
      other.title == title &&
      other.caption == caption &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(entryId, date, title, caption, amount);
}

@immutable
class AccountActivityRow {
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
  bool operator ==(Object other) =>
      other is AccountActivityRow &&
      other.accountID == accountID &&
      other.name == name &&
      other.spent == spent &&
      other.income == income &&
      other.sharePercent == sharePercent;

  @override
  int get hashCode => Object.hash(accountID, name, spent, income, sharePercent);
}

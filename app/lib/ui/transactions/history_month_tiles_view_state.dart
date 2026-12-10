import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

@immutable
class HistoryMonthTilesKey {
  const HistoryMonthTilesKey._({required this.month});

  factory HistoryMonthTilesKey.forMonth(DateTime date) =>
      HistoryMonthTilesKey._(month: startOfMonthUtc(date));

  final DateTime month;

  @override
  bool operator ==(Object other) =>
      other is HistoryMonthTilesKey && other.month == month;

  @override
  int get hashCode => month.hashCode;
}

@immutable
class HistoryMonthTilesViewState {
  const HistoryMonthTilesViewState({required this.body});

  final HistoryMonthTilesBody body;

  @override
  bool operator ==(Object other) =>
      other is HistoryMonthTilesViewState && other.body == body;

  @override
  int get hashCode => body.hashCode;
}

sealed class HistoryMonthTilesBody {
  const HistoryMonthTilesBody();
}

@immutable
final class HistoryMonthTilesHidden extends HistoryMonthTilesBody {
  const HistoryMonthTilesHidden();

  @override
  bool operator ==(Object other) => other is HistoryMonthTilesHidden;

  @override
  int get hashCode => (HistoryMonthTilesHidden).hashCode;
}

@immutable
final class HistoryMonthTilesShown extends HistoryMonthTilesBody {
  const HistoryMonthTilesShown({
    required this.biggest,
    required this.byAccount,
  });

  final HistoryTile<List<BiggestEntryRow>> biggest;
  final HistoryTile<List<AccountActivityRow>> byAccount;

  @override
  bool operator ==(Object other) =>
      other is HistoryMonthTilesShown &&
      other.biggest == biggest &&
      other.byAccount == byAccount;

  @override
  int get hashCode => Object.hash(biggest, byAccount);
}

sealed class HistoryTile<T> {
  const HistoryTile();
}

@immutable
final class HistoryTilePending<T> extends HistoryTile<T> {
  const HistoryTilePending();

  @override
  bool operator ==(Object other) => other is HistoryTilePending<T>;

  @override
  int get hashCode => (HistoryTilePending<T>).hashCode;
}

@immutable
final class HistoryTileFailed<T> extends HistoryTile<T> {
  const HistoryTileFailed();

  @override
  bool operator ==(Object other) => other is HistoryTileFailed<T>;

  @override
  int get hashCode => (HistoryTileFailed<T>).hashCode;
}

@immutable
final class HistoryTileReady<T> extends HistoryTile<T> {
  const HistoryTileReady(this.content);

  final T content;

  @override
  bool operator ==(Object other) =>
      other is HistoryTileReady<T> && _contentEquals(other.content, content);

  @override
  int get hashCode => Object.hash(HistoryTileReady<T>, _contentHash(content));
}

bool _contentEquals(Object? a, Object? b) {
  if (a is List && b is List) return listEquals(a, b);
  return a == b;
}

int _contentHash(Object? content) =>
    content is List ? Object.hashAll(content) : content.hashCode;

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

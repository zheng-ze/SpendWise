import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - Tile state
@immutable
sealed class TrendsTile<T> {
  const TrendsTile();
}

@immutable
class TrendsTilePending<T> extends TrendsTile<T> {
  const TrendsTilePending();

  @override
  bool operator ==(Object other) =>
      other is TrendsTilePending<T> && other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

@immutable
class TrendsTileFailed<T> extends TrendsTile<T> {
  const TrendsTileFailed();

  @override
  bool operator ==(Object other) =>
      other is TrendsTileFailed<T> && other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

@immutable
class TrendsTileReady<T> extends TrendsTile<T> {
  const TrendsTileReady(this.content);

  final T content;

  @override
  bool operator ==(Object other) =>
      other is TrendsTileReady<T> &&
      other.runtimeType == runtimeType &&
      other.content == content;

  @override
  int get hashCode => Object.hash(runtimeType, content);
}

@immutable
class TrendsTiles {
  const TrendsTiles({
    required this.categoryMovers,
    required this.fixedVsFlexible,
    required this.savingsRate,
    required this.dayOfWeek,
  });

  final TrendsTile<TrendsCategoryMovers> categoryMovers;
  final TrendsTile<TrendsFixedVsFlexible> fixedVsFlexible;
  final TrendsTile<TrendsSavingsRate> savingsRate;
  final TrendsTile<TrendsDayOfWeek> dayOfWeek;

  @override
  bool operator ==(Object other) =>
      other is TrendsTiles &&
      other.categoryMovers == categoryMovers &&
      other.fixedVsFlexible == fixedVsFlexible &&
      other.savingsRate == savingsRate &&
      other.dayOfWeek == dayOfWeek;

  @override
  int get hashCode =>
      Object.hash(categoryMovers, fixedVsFlexible, savingsRate, dayOfWeek);
}

// MARK: - Category movers
enum TrendsMoverDirection { up, down }

@immutable
class TrendsCategoryMovers {
  TrendsCategoryMovers({
    required this.aside,
    required List<TrendsMoverRow> rows,
    required this.qualifier,
    this.emptyMessage,
  }) : rows = List.unmodifiable(rows);

  final String? aside;
  final List<TrendsMoverRow> rows;
  final String? qualifier;
  final String? emptyMessage;

  @override
  bool operator ==(Object other) =>
      other is TrendsCategoryMovers &&
      other.aside == aside &&
      listEquals(other.rows, rows) &&
      other.qualifier == qualifier &&
      other.emptyMessage == emptyMessage;

  @override
  int get hashCode =>
      Object.hash(aside, Object.hashAll(rows), qualifier, emptyMessage);
}

@immutable
class TrendsMoverRow {
  const TrendsMoverRow({
    required this.name,
    required this.direction,
    required this.caption,
    required this.amount,
    required this.percent,
    required this.amountKind,
  });

  final String name;
  final TrendsMoverDirection direction;
  final String caption;
  final String amount;
  final String? percent;
  final AmountKind amountKind;

  @override
  bool operator ==(Object other) =>
      other is TrendsMoverRow &&
      other.name == name &&
      other.direction == direction &&
      other.caption == caption &&
      other.amount == amount &&
      other.percent == percent &&
      other.amountKind == amountKind;

  @override
  int get hashCode =>
      Object.hash(name, direction, caption, amount, percent, amountKind);
}

// MARK: - Fixed vs flexible
@immutable
class TrendsFixedVsFlexible {
  const TrendsFixedVsFlexible({
    required this.aside,
    required this.planned,
    required this.everyday,
    required this.qualifier,
    this.emptyMessage,
  });

  final String? aside;
  final TrendsSplitPart? planned;
  final TrendsSplitPart? everyday;
  final String? qualifier;
  final String? emptyMessage;

  @override
  bool operator ==(Object other) =>
      other is TrendsFixedVsFlexible &&
      other.aside == aside &&
      other.planned == planned &&
      other.everyday == everyday &&
      other.qualifier == qualifier &&
      other.emptyMessage == emptyMessage;

  @override
  int get hashCode =>
      Object.hash(aside, planned, everyday, qualifier, emptyMessage);
}

@immutable
class TrendsSplitPart {
  const TrendsSplitPart({
    required this.label,
    required this.amount,
    required this.share,
    required this.flexTenths,
  });

  final String label;
  final String amount;
  final String share;
  final int flexTenths;

  @override
  bool operator ==(Object other) =>
      other is TrendsSplitPart &&
      other.label == label &&
      other.amount == amount &&
      other.share == share &&
      other.flexTenths == flexTenths;

  @override
  int get hashCode => Object.hash(label, amount, share, flexTenths);
}

// MARK: - Savings rate
@immutable
class TrendsSavingsRate {
  TrendsSavingsRate({
    required this.averageTitle,
    required this.averageSublabel,
    required this.averageValue,
    required this.averageKind,
    required this.aside,
    required List<TrendsSavingsBar> bars,
    required this.selectedIndex,
    required this.qualifier,
    this.emptyMessage,
  }) : bars = List.unmodifiable(bars);

  final String averageTitle;
  final String averageSublabel;
  final String averageValue;
  final AmountKind averageKind;
  final String aside;
  final List<TrendsSavingsBar> bars;
  final int selectedIndex;
  final String qualifier;
  final String? emptyMessage;

  @override
  bool operator ==(Object other) =>
      other is TrendsSavingsRate &&
      other.averageTitle == averageTitle &&
      other.averageSublabel == averageSublabel &&
      other.averageValue == averageValue &&
      other.averageKind == averageKind &&
      other.aside == aside &&
      listEquals(other.bars, bars) &&
      other.selectedIndex == selectedIndex &&
      other.qualifier == qualifier &&
      other.emptyMessage == emptyMessage;

  @override
  int get hashCode => Object.hash(
    averageTitle,
    averageSublabel,
    averageValue,
    averageKind,
    aside,
    Object.hashAll(bars),
    selectedIndex,
    qualifier,
    emptyMessage,
  );
}

@immutable
class TrendsSavingsBar {
  const TrendsSavingsBar({
    required this.label,
    required this.semanticLabel,
    required this.value,
    required this.status,
  });

  final String label;
  final String semanticLabel;
  final double value;
  final MonthBarStatus status;

  @override
  bool operator ==(Object other) =>
      other is TrendsSavingsBar &&
      other.label == label &&
      other.semanticLabel == semanticLabel &&
      other.value == value &&
      other.status == status;

  @override
  int get hashCode => Object.hash(label, semanticLabel, value, status);
}

// MARK: - Day of week
@immutable
class TrendsDayOfWeek {
  TrendsDayOfWeek({
    required this.aside,
    required this.peak,
    required List<TrendsWeekdayBar> bars,
    required this.selectedIndex,
    required this.qualifier,
    this.emptyMessage,
  }) : bars = List.unmodifiable(bars);

  final String aside;
  final TrendsDayOfWeekPeak? peak;
  final List<TrendsWeekdayBar> bars;
  final int? selectedIndex;
  final String qualifier;
  final String? emptyMessage;

  @override
  bool operator ==(Object other) =>
      other is TrendsDayOfWeek &&
      other.aside == aside &&
      other.peak == peak &&
      listEquals(other.bars, bars) &&
      other.selectedIndex == selectedIndex &&
      other.qualifier == qualifier &&
      other.emptyMessage == emptyMessage;

  @override
  int get hashCode => Object.hash(
    aside,
    peak,
    Object.hashAll(bars),
    selectedIndex,
    qualifier,
    emptyMessage,
  );
}

@immutable
class TrendsDayOfWeekPeak {
  const TrendsDayOfWeekPeak({
    required this.title,
    required this.sublabel,
    required this.amount,
    required this.amountKind,
  });

  final String title;
  final String sublabel;
  final String amount;
  final AmountKind amountKind;

  @override
  bool operator ==(Object other) =>
      other is TrendsDayOfWeekPeak &&
      other.title == title &&
      other.sublabel == sublabel &&
      other.amount == amount &&
      other.amountKind == amountKind;

  @override
  int get hashCode => Object.hash(title, sublabel, amount, amountKind);
}

@immutable
class TrendsWeekdayBar {
  const TrendsWeekdayBar({
    required this.label,
    required this.semanticLabel,
    required this.value,
    required this.status,
  });

  final String label;
  final String semanticLabel;
  final double value;
  final MonthBarStatus status;

  @override
  bool operator ==(Object other) =>
      other is TrendsWeekdayBar &&
      other.label == label &&
      other.semanticLabel == semanticLabel &&
      other.value == value &&
      other.status == status;

  @override
  int get hashCode => Object.hash(label, semanticLabel, value, status);
}

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ui/common/charts/month_bars.dart';
import 'package:spendwise/ui/format/money_format.dart';

// MARK: - Tile state
@immutable
sealed class TrendsTile<T> {
  const TrendsTile();
}

class TrendsTilePending<T> extends TrendsTile<T> with Equatable {
  const TrendsTilePending();

  @override
  List<Object?> get props => [runtimeType];
}

class TrendsTileFailed<T> extends TrendsTile<T> with Equatable {
  const TrendsTileFailed();

  @override
  List<Object?> get props => [runtimeType];
}

class TrendsTileReady<T> extends TrendsTile<T> with Equatable {
  const TrendsTileReady(this.content);

  final T content;

  @override
  List<Object?> get props => [runtimeType, content];
}

class TrendsTiles extends Equatable {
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
  List<Object?> get props => [
    categoryMovers,
    fixedVsFlexible,
    savingsRate,
    dayOfWeek,
  ];
}

// MARK: - Category movers
enum TrendsMoverDirection { up, down }

class TrendsCategoryMovers extends Equatable {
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
  List<Object?> get props => [aside, rows, qualifier, emptyMessage];
}

class TrendsMoverRow extends Equatable {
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
  List<Object?> get props => [
    name,
    direction,
    caption,
    amount,
    percent,
    amountKind,
  ];
}

// MARK: - Fixed vs flexible
class TrendsFixedVsFlexible extends Equatable {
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
  List<Object?> get props => [
    aside,
    planned,
    everyday,
    qualifier,
    emptyMessage,
  ];
}

class TrendsSplitPart extends Equatable {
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
  List<Object?> get props => [label, amount, share, flexTenths];
}

// MARK: - Savings rate
class TrendsSavingsRate extends Equatable {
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
  List<Object?> get props => [
    averageTitle,
    averageSublabel,
    averageValue,
    averageKind,
    aside,
    bars,
    selectedIndex,
    qualifier,
    emptyMessage,
  ];
}

class TrendsSavingsBar extends Equatable {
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
  List<Object?> get props => [label, semanticLabel, value, status];
}

// MARK: - Day of week
class TrendsDayOfWeek extends Equatable {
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
  List<Object?> get props => [
    aside,
    peak,
    bars,
    selectedIndex,
    qualifier,
    emptyMessage,
  ];
}

class TrendsDayOfWeekPeak extends Equatable {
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
  List<Object?> get props => [title, sublabel, amount, amountKind];
}

class TrendsWeekdayBar extends Equatable {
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
  List<Object?> get props => [label, semanticLabel, value, status];
}

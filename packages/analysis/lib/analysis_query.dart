import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/first_record_month.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class ItemsInput {
  ItemsInput({
    required this.ledger,
    required this.items,
    required this.today,
    required this.rules,
  });

  final LedgerView ledger;

  final List<AnalysisItem> items;

  final DateTime today;

  final InsightRules rules;

  late final DateTime? firstRecord = firstRecordMonth(ledger);
}

// MARK: - Query kinds

sealed class AnalysisQuery<T> extends Equatable {
  const AnalysisQuery();

  @override
  List<Object?> get props => const [];
}

abstract class LedgerQuery<T> extends AnalysisQuery<T> {
  const LedgerQuery();

  T evaluate(LedgerView ledger);
}

abstract class DatedLedgerQuery<T> extends AnalysisQuery<T> {
  const DatedLedgerQuery();

  T evaluate(LedgerView ledger, DateTime today);
}

abstract class ItemsQuery<T> extends AnalysisQuery<T> {
  const ItemsQuery();

  T evaluate(ItemsInput input);
}

// MARK: - Normalization

DateRange canonicalWindow(DateRange window) {
  return DateRange(startOfDayUtc(window.start), startOfDayUtc(window.end));
}

void rejectFuture({
  required bool isFuture,
  required Object value,
  required String name,
  required String message,
}) {
  if (isFuture) throw ArgumentError.value(value, name, message);
}

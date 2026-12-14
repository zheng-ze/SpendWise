import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';

// MARK: - Items input

class ItemsInput {
  const ItemsInput({
    required this.ledger,
    required this.items,
    required this.today,
    required this.rules,
  });

  final LedgerView ledger;

  final List<AnalysisItem> items;

  final DateTime today;

  final InsightRules rules;
}

// MARK: - Query kinds

sealed class AnalysisQuery<T> extends Equatable {
  const AnalysisQuery();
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

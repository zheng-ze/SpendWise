import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:spendwise/boot/money_manager_import.dart';

enum OrderingRule { r1, r2, r3, r4, r5 }

class Violation extends Equatable {
  const new(this.rule, this.detail);

  final OrderingRule rule;

  final String detail;

  @override
  List<Object?> get props => [rule, detail];

  @override
  String toString() => '${rule.name}: $detail';
}

bool sameContents(LedgerView a, LedgerView b) =>
    mapEquals(a.moneySources, b.moneySources) &&
    mapEquals(a.entries, b.entries) &&
    mapEquals(a.binnedEntries, b.binnedEntries) &&
    mapEquals(a.categories, b.categories) &&
    mapEquals(a.plans, b.plans) &&
    mapEquals(a.budgets, b.budgets);

Violation? checkFlushReturned({
  required int callIndex,
  required int committedIndex,
}) {
  if (committedIndex >= callIndex) return null;
  return Violation(
    OrderingRule.r1,
    'flush called at batch $callIndex returned with batch '
    '$committedIndex committed',
  );
}

Violation? checkFlushThrew({
  required int callIndex,
  required int committedIndex,
}) {
  if (committedIndex < callIndex) return null;
  return Violation(
    OrderingRule.r4,
    'flush called at batch $callIndex threw with batch $committedIndex '
    'committed',
  );
}

Violation? checkFlushWaiting({
  required int callIndex,
  required int committedIndex,
}) {
  if (committedIndex < callIndex) return null;
  return Violation(
    OrderingRule.r4,
    'flush called at batch $callIndex still waits with batch '
    '$committedIndex committed',
  );
}

Violation? checkDisk({
  required LedgerView disk,
  required List<LedgerView> history,
  required int committedIndex,
}) {
  if (sameContents(disk, history[committedIndex])) return null;
  return Violation(
    OrderingRule.r2,
    'disk differs from the contents at committed batch $committedIndex',
  );
}

Violation? checkImport({
  required ImportOutcome outcome,
  required int importIndex,
  required int? rollbackIndex,
  required int committedIndex,
}) {
  if (outcome is ImportSucceeded) {
    if (committedIndex >= importIndex) return null;
    return Violation(
      OrderingRule.r3,
      'import at batch $importIndex reported success with batch '
      '$committedIndex committed',
    );
  }
  if (outcome is! ImportSaveFailed || rollbackIndex == null) {
    return Violation(OrderingRule.r3, 'import ended as $outcome');
  }
  final showsImport =
      committedIndex >= importIndex && committedIndex < rollbackIndex;
  if (!showsImport) return null;
  return Violation(
    OrderingRule.r3,
    'import at batch $importIndex reported failure but a relaunch shows it: '
    'batch $committedIndex committed, rollback is batch $rollbackIndex',
  );
}

Violation? checkSettled({
  required bool diskMatchesLedger,
  required int pendingChanges,
  required int unsettledFlushes,
  required bool importUnsettled,
}) {
  final isSettled =
      diskMatchesLedger &&
      pendingChanges == 0 &&
      unsettledFlushes == 0 &&
      !importUnsettled;
  if (isSettled) return null;
  return Violation(
    OrderingRule.r5,
    'after every save succeeded: disk matches ledger $diskMatchesLedger, '
    '$pendingChanges changes pending, $unsettledFlushes flushes unsettled, '
    'import unsettled $importUnsettled',
  );
}

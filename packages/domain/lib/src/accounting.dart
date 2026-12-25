import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting/net_worth.dart';
import 'package:domain/src/accounts/account.dart';
import 'package:domain/src/accounts/account_type.dart';
import 'package:domain/src/entries/category_resolution.dart';
import 'package:domain/src/entries/category_resolver.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/entries/holder_referencing.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/time/calendar_day.dart';

abstract final class Accounting {
  static bool applies(Entry entry, Set<String> sourceIDs) {
    if (!sourceIDs.contains(entry.sourceID)) return false;

    final destination = entry.destinationID;
    if (destination == null) return true;

    return sourceIDs.contains(destination);
  }

  static Decimal balance({
    required String of,
    required List<Entry> entries,
    required Set<String> sourceIDs,
  }) {
    final holderID = normalizedID(of);
    var total = Decimal.zero;
    for (final entry in entries) {
      if (!applies(entry, sourceIDs)) continue;

      if (entry.isTransfer) {
        if (entry.destinationID == holderID) total += entry.amount;
        if (entry.sourceID == holderID) total -= entry.amount;
      } else if (entry.sourceID == holderID) {
        total += entry.amount;
      }
    }
    return total;
  }

  static Decimal accountTotal(
    Account account, {
    required List<Entry> entries,
    required Set<String> sourceIDs,
    required Set<String> activePockets,
  }) {
    var total = balance(of: account.id, entries: entries, sourceIDs: sourceIDs);
    for (final pocketID in account.subPocketIDs) {
      if (!activePockets.contains(pocketID)) continue;

      total += balance(of: pocketID, entries: entries, sourceIDs: sourceIDs);
    }
    return total;
  }

  static NetWorth netWorth(LedgerView ledger, {DateTime? before}) {
    final sourceIDs = ledger.moneySources.keys.toSet();
    final activePockets = ledger.activeSources;
    final cutoff = before == null ? null : startOfDayUtc(before);
    final entries = [
      for (final entry in ledger.entries.values)
        if (cutoff == null || entry.date.isBefore(cutoff)) entry,
    ];

    var asset = Decimal.zero;
    var liability = Decimal.zero;

    for (final source in ledger.moneySources.values) {
      final account = source.asAccount;
      if (account == null ||
          !account.lifecycle.isActive ||
          !account.includeInNetWorth) {
        continue;
      }

      final total = accountTotal(
        account,
        entries: entries,
        sourceIDs: sourceIDs,
        activePockets: activePockets,
      );
      if (total < Decimal.zero) {
        liability -= total;
      } else {
        asset += total;
      }
    }

    return NetWorth(asset, liability);
  }

  static ({Decimal income, Decimal expense}) totals(
    Entry entry,
    LedgerView ledger, {
    required Set<String> sourceIDs,
  }) {
    if (!applies(entry, sourceIDs) || !entry.includeInAnalysis) {
      return (income: Decimal.zero, expense: Decimal.zero);
    }

    switch (entry.kind) {
      case EntryKind.transfer:
        var income = Decimal.zero;
        var expense = Decimal.zero;
        if (expensingType(entry.destinationID, ledger) != null) {
          expense = entry.amount;
        }
        if (expensingType(entry.sourceID, ledger) != null) {
          income = entry.amount;
        }
        return (income: income, expense: expense);

      case EntryKind.income:
        return (income: entry.amount, expense: Decimal.zero);

      case EntryKind.expense:
        return (income: Decimal.zero, expense: -entry.amount);
    }
  }

  static AccountType? expensingType(String? holderID, LedgerView ledger) {
    final holder = ledger.moneySources[holderID];
    if (holder == null || !holder.incomingTransfersAsExpenses) return null;

    final account = holder.asAccount ?? ledger.owningAccount(holder.id);
    final type = account?.type;
    return type != null && type.allowsTransfersAsExpense ? type : null;
  }

  static CategoryResolution resolveCategory(Entry entry, LedgerView ledger) =>
      resolveEntryCategory(entry, ledger.categories);

  static bool includedInAnalysis(Entry entry, LedgerView ledger) {
    if (!entry.includeInAnalysis) return false;
    return resolveCategory(entry, ledger) is! Excluded;
  }
}

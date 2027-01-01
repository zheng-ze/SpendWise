import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';
import 'package:test_support/test_support.dart';

import 'generated/net_worth_cases.g.dart';

LedgerState _ledger(WorthCase worthCase) {
  final accounts = [
    for (final row in worthCase.accounts)
      account(
        row.id,
        type: AccountType.values.byName(row.type),
        subPocketIDs: row.pockets.toSet(),
        incomingTransfersAsExpenses: row.expensing,
        includeInNetWorth: row.included,
        lifecycle: LifecycleState.values.byName(row.lifecycle),
      ),
  ];
  final pockets = [
    for (final row in worthCase.pockets)
      pocket(
        row.id,
        incomingTransfersAsExpenses: row.expensing,
        lifecycle: LifecycleState.values.byName(row.lifecycle),
      ),
  ];
  final entries = _entries(worthCase);
  return LedgerState(
    moneySources: {
      for (final row in accounts) row.id: MoneySource.account(row),
      for (final row in pockets) row.id: MoneySource.pocket(row),
    },
    entries: {for (final row in entries) row.id: row},
  );
}

List<Entry> _entries(WorthCase worthCase) => [
  for (final (index, row) in worthCase.entries.indexed)
    entry(
      id: uuid(index + 1),
      date: DateTime.utc(2026, 3, row.day),
      amount: dec(row.amount),
      sourceID: row.source,
      destinationID: row.destination,
      includeInAnalysis: row.analyzed,
    ),
];

DateTime? _before(WorthCase worthCase) {
  final moment = worthCase.before;
  return moment == null ? null : DateTime.utc(2026, 3, moment.day, moment.hour);
}

NetWorth _expected(WorthCase worthCase) =>
    NetWorth(dec(worthCase.asset), dec(worthCase.liability));

bool _counts(Account account) =>
    account.lifecycle.isActive && account.includeInNetWorth;

bool _countsPocket(SubPocket pocket) => pocket.lifecycle.isActive;

bool _dated(Entry entry, DateTime? before) =>
    before == null || entry.date.isBefore(startOfDayUtc(before));

NetWorth _split(List<Decimal> totals) {
  var asset = Decimal.zero;
  var liability = Decimal.zero;
  for (final total in totals) {
    if (total < Decimal.zero) {
      liability -= total;
    } else {
      asset += total;
    }
  }
  return NetWorth(asset, liability);
}

bool _expenses(String? holderID, LedgerState ledger) =>
    Accounting.expensingType(holderID, ledger) != null;

final class _Rules {
  const _Rules({
    this.counts = _counts,
    this.countsPocket = _countsPocket,
    this.dated = _dated,
    this.split = _split,
    this.expenses = _expenses,
    this.swapped = false,
  });

  final bool Function(Account account) counts;
  final bool Function(SubPocket pocket) countsPocket;
  final bool Function(Entry entry, DateTime? before) dated;
  final NetWorth Function(List<Decimal> totals) split;
  final bool Function(String? holderID, LedgerState ledger) expenses;
  final bool swapped;
}

NetWorth _netted(List<Decimal> totals) =>
    _split([totals.fold(Decimal.zero, (sum, total) => sum + total)]);

bool _ignoringTheType(String? holderID, LedgerState ledger) =>
    ledger.moneySources[holderID]?.incomingTransfersAsExpenses ?? false;

bool _readingTheOwnerFlag(String? holderID, LedgerState ledger) {
  final holder = ledger.moneySources[holderID];
  if (holder == null) return false;

  final owner = holder.asAccount ?? ledger.owningAccount(holder.id);
  if (owner == null) return false;

  return owner.incomingTransfersAsExpenses &&
      owner.type.allowsTransfersAsExpense;
}

bool _flaggedOut(Account account) => account.lifecycle.isActive;

bool _inactiveToo(Account account) => account.includeInNetWorth;

bool _everyPocket(SubPocket pocket) => true;

bool _untruncated(Entry entry, DateTime? before) =>
    before == null || entry.date.isBefore(before);

bool _inclusive(Entry entry, DateTime? before) =>
    before == null || !entry.date.isAfter(startOfDayUtc(before));

const Map<String, _Rules> _wrong = {
  'nets assets against liabilities': _Rules(split: _netted),
  'counts accounts flagged out': _Rules(counts: _flaggedOut),
  'counts inactive accounts': _Rules(counts: _inactiveToo),
  'counts inactive pockets': _Rules(countsPocket: _everyPocket),
  'keeps the time of the cutoff': _Rules(dated: _untruncated),
  'includes the cutoff day': _Rules(dated: _inclusive),
  'swaps the expensing ends': _Rules(swapped: true),
  'ignores the account type': _Rules(expenses: _ignoringTheType),
  'reads the flag of the owner': _Rules(expenses: _readingTheOwnerFlag),
};

Decimal _totalWith(
  _Rules rules,
  Account account,
  LedgerState ledger,
  DateTime? before,
) {
  final entries = [
    for (final row in ledger.entries.values)
      if (rules.dated(row, before)) row,
  ];
  final pocketIDs = [
    for (final id in account.subPocketIDs)
      if (ledger.moneySources[id]?.asPocket case final pocket?)
        if (rules.countsPocket(pocket)) id,
  ];
  final sourceIDs = ledger.moneySources.keys.toSet();
  return [account.id, ...pocketIDs].fold(
    Decimal.zero,
    (sum, id) =>
        sum +
        Accounting.balance(of: id, entries: entries, sourceIDs: sourceIDs),
  );
}

NetWorth _netWorthWith(_Rules rules, WorthCase worthCase) {
  final ledger = _ledger(worthCase);
  final before = _before(worthCase);
  final accounts = ledger.moneySources.values
      .map((source) => source.asAccount)
      .nonNulls
      .where(rules.counts);
  return rules.split([
    for (final row in accounts) _totalWith(rules, row, ledger, before),
  ]);
}

({Decimal income, Decimal expense}) _totalsWith(
  _Rules rules,
  Entry row,
  LedgerState ledger,
) {
  final sourceIDs = ledger.moneySources.keys.toSet();
  final counted = Accounting.applies(row, sourceIDs) && row.includeInAnalysis;
  if (!row.isTransfer || !counted) {
    return Accounting.totals(row, ledger, sourceIDs: sourceIDs);
  }

  final incoming = rules.expenses(row.sourceID, ledger);
  final outgoing = rules.expenses(row.destinationID, ledger);
  final income = rules.swapped ? outgoing : incoming;
  final expense = rules.swapped ? incoming : outgoing;
  return (
    income: income ? row.amount : Decimal.zero,
    expense: expense ? row.amount : Decimal.zero,
  );
}

bool _totalsDisagree(_Rules rules, WorthCase worthCase) {
  final ledger = _ledger(worthCase);
  final rows = _entries(worthCase);
  return rows.indexed.any((indexed) {
    final (index, row) = indexed;
    final expected = worthCase.contributions[index];
    final actual = _totalsWith(rules, row, ledger);
    return actual.income != dec(expected.income) ||
        actual.expense != dec(expected.expense);
  });
}

bool _disagrees(_Rules rules, WorthCase worthCase) =>
    _netWorthWith(rules, worthCase) != _expected(worthCase) ||
    _totalsDisagree(rules, worthCase);

Iterable<WorthCase> _caughtBy(_Rules rules) =>
    worthCases.where((row) => _disagrees(rules, row));

void _expectNetWorth(WorthCase worthCase) {
  final ledger = _ledger(worthCase);
  final before = _before(worthCase);
  final sourceIDs = ledger.moneySources.keys.toSet();
  final entries = [
    for (final row in _entries(worthCase))
      if (_dated(row, before)) row,
  ];

  expect(Accounting.netWorth(ledger, before: before), _expected(worthCase));
  for (final (account: id, :total) in worthCase.totals) {
    final found = ledger.moneySources[id]?.asAccount;
    expect(found, isNotNull, reason: id);
    if (found == null) continue;

    final actual = Accounting.accountTotal(
      found,
      entries: entries,
      sourceIDs: sourceIDs,
      activePockets: ledger.activeSources,
    );
    expect(actual, dec(total), reason: id);
  }
}

void _expectContributions(WorthCase worthCase) {
  final ledger = _ledger(worthCase);
  final sourceIDs = ledger.moneySources.keys.toSet();

  for (final (index, row) in _entries(worthCase).indexed) {
    final expected = worthCase.contributions[index];
    final actual = Accounting.totals(row, ledger, sourceIDs: sourceIDs);

    expect(actual.income, dec(expected.income), reason: 'income $index');
    expect(actual.expense, dec(expected.expense), reason: 'expense $index');
    expect(
      Accounting.expensingType(row.sourceID, ledger)?.name,
      expected.sourceType,
      reason: 'source $index',
    );
    expect(
      Accounting.expensingType(row.destinationID, ledger)?.name,
      expected.destinationType,
      reason: 'destination $index',
    );
  }
}

void main() {
  group('net worth proof cases', () {
    for (final worthCase in worthCases) {
      test(worthCase.name, () {
        _expectNetWorth(worthCase);
        _expectContributions(worthCase);
      });
    }
  });

  group('a rebuilt net worth and totals', () {
    test('matches every case with the real rules', () {
      expect(_caughtBy(const _Rules()), isEmpty);
    });

    for (final MapEntry(key: name, value: rules) in _wrong.entries) {
      test('is caught when it $name', () {
        expect(_caughtBy(rules), isNotEmpty);
      });
    }
  });
}

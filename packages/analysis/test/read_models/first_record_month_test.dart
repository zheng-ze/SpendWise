import 'package:analysis/read_models/first_record_month.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

final _checking = uuid(1);
final _hidden = uuid(2);

LedgerState _ledger() {
  final state = LedgerState();
  state.addAccount(account(_checking, type: AccountType.checking));
  state.addAccount(account(_hidden, includeInNetWorth: false));
  return state;
}

void _record(
  LedgerState state,
  DateTime date, {
  String? sourceID,
  bool includeInAnalysis = true,
}) {
  state.addEntry(
    entry(
      date: date,
      sourceID: sourceID ?? _checking,
      includeInAnalysis: includeInAnalysis,
    ),
  );
}

void main() {
  test('is null for an empty ledger', () {
    expect(firstRecordMonth(LedgerState()), isNull);
  });

  test('uses the earliest entry of any order', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 2, 10));
    _record(state, DateTime.utc(2027, 1, 20));
    _record(state, DateTime.utc(2027, 3, 5));

    expect(firstRecordMonth(state), DateTime.utc(2027, 1, 1));
  });

  test('counts system entries', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 1, 20));
    state.setOpeningBalance(
      Decimal.fromInt(100),
      _checking,
      date: DateTime.utc(2026, 11, 3),
    );

    expect(firstRecordMonth(state), DateTime.utc(2026, 11, 1));
  });

  test('counts an entry excluded from analysis', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 2, 10));
    _record(state, DateTime.utc(2027, 1, 20), includeInAnalysis: false);

    expect(firstRecordMonth(state), DateTime.utc(2027, 1, 1));
  });

  test('counts an entry on an account left out of net worth', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 2, 10));
    _record(state, DateTime.utc(2026, 12, 20), sourceID: _hidden);

    expect(firstRecordMonth(state), DateTime.utc(2026, 12, 1));
  });

  test('ignores a binned entry dated before every active entry', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 2, 10));
    final binned = entry(date: DateTime.utc(2026, 6, 1), sourceID: _checking);
    state.addEntry(binned);
    state.archiveEntry(binned.id);

    expect(firstRecordMonth(state), DateTime.utc(2027, 2, 1));
  });

  test('collapses day of month and time of day to the first of the month', () {
    final state = _ledger();
    _record(state, DateTime.utc(2027, 4, 28, 23, 59, 59));

    expect(firstRecordMonth(state), DateTime.utc(2027, 4, 1));
  });
}

import 'package:analysis/summaries/by_account.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';

const _seedChecking = 'DBS Checking';
const _seedSavings = 'OCBC Savings';
const _seedCard = 'Amex Card';

final _today = DateTime.utc(2026, 10, 3);
final _window = DateRange(DateTime.utc(2026, 10, 1), DateTime.utc(2026, 11, 1));

Decimal _d(String value) => Decimal.parse(value);

AccountActivity _row(ByAccount result, String accountID) {
  return result.accounts.singleWhere((row) => row.account.id == accountID);
}

void _expectRow(
  AccountActivity row, {
  required String spent,
  required String income,
}) {
  expect(row.spent, _d(spent));
  expect(row.income, _d(income));
}

String _idNamed(LedgerView state, String name) =>
    state.moneySources.values.where((s) => s.name == name).first.id;

void main() {
  test('octoberSeedMatchesTheTicketFigures', () {
    final state = LedgerState();
    buildSeed(state, today: _today);

    final result = byAccount(ledger: state, window: _window);

    final checking = _row(result, _idNamed(state, _seedChecking));
    final savings = _row(result, _idNamed(state, _seedSavings));
    final card = _row(result, _idNamed(state, _seedCard));
    _expectRow(checking, spent: '31.00', income: '3200.00');
    expect(checking.spendingSharePercent, _d('18.5'));
    _expectRow(savings, spent: '0.00', income: '0.00');
    expect(savings.spendingSharePercent, _d('0.0'));
    _expectRow(card, spent: '136.40', income: '0.00');
    expect(card.spendingSharePercent, _d('81.5'));
    expect(result.totalSpent, _d('167.40'));
  });
}

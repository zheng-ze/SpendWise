import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

const _missingHolderID = '4f2c1b90-3e5d-4a18-9c7b-6d0e2a1f8b43';

class _Probe {
  new(Ledger ledger) {
    ledger.bus.subscribe().listen(batches.add);
    ledger.addListener(() => notifications++);
  }

  final batches = <List<LedgerChange>>[];
  int notifications = 0;
}

LedgerState _validReplacement() {
  final account = testAccount();
  return LedgerState(moneySources: {account.id: MoneySource.account(account)});
}

LedgerState _invalidReplacement() {
  final entry = testEntry(sourceID: _missingHolderID);
  return LedgerState(entries: {entry.id: entry});
}

Future<List<LedgerChange>> _replace(Ledger ledger, LedgerState replacement) {
  return ledger.runExclusive((replace) async => replace(replacement));
}

void main() {
  test('replaceContentsAdvancesRevisionOnce', () async {
    final ledger = Ledger();
    ledger.commands.addAccount(testAccount());
    final before = ledger.revision;

    await _replace(ledger, _validReplacement());

    expect(ledger.revision, before + 1);
  });

  test('replaceContentsPublishesOneBatchAndNotifiesOnce', () async {
    final ledger = Ledger();
    ledger.commands.addAccount(testAccount());
    final probe = _Probe(ledger);

    final changes = await _replace(ledger, _validReplacement());

    expect(probe.batches, [changes]);
    expect(probe.notifications, 1);
  });

  test('replaceContentsSwapsTheLedgerContents', () async {
    final ledger = Ledger();
    ledger.commands.addAccount(testAccount());
    final replacement = _validReplacement();

    await _replace(ledger, replacement);

    expect(ledger.state.moneySources, replacement.moneySources);
  });

  test('emptyReplacementOfEmptyLedgerPublishesNothing', () async {
    final ledger = Ledger();
    final probe = _Probe(ledger);

    final changes = await _replace(ledger, LedgerState());

    expect(changes, isEmpty);
    expect(ledger.revision, 0);
    expect(probe.batches, isEmpty);
    expect(probe.notifications, 0);
  });

  test('invalidReplacementLeavesRevisionAndPublishesNothing', () async {
    final ledger = Ledger();
    ledger.commands.addAccount(testAccount());
    final probe = _Probe(ledger);

    await expectLater(
      _replace(ledger, _invalidReplacement()),
      throwsA(isA<LedgerInvariantViolation>()),
    );

    expect(ledger.revision, 1);
    expect(probe.batches, isEmpty);
    expect(probe.notifications, 0);
  });
}

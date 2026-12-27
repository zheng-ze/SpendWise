import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_boot_provider.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ui/stats/trends/trends_body.dart';
import 'package:spendwise/ui/stats/trends/trends_intent.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';

import '../../support/boot_ready.dart';
import '../../support/in_memory_ledger_store.dart';
import '../../support/ledger_session_support.dart';

void main() {
  test('trendsRebuildsAgainstTheReplacementSession', () async {
    final container = sessionContainer(
      InMemoryLedgerStore(state: stateWithExpense(), hasSeeded: true),
      syncComputeRunner,
    );
    await readyPhase(container);

    final before = await _openTrends(container);
    expect(before.value.headline.amount, r'-S$10.00');
    final oldCache = readySession(container).analysisCache;
    await before.close();

    await container.read(appBootProvider.notifier).retry();
    final secondReady = await readyPhase(container);
    final newCache = readySession(container).analysisCache;
    expect(identical(newCache, oldCache), isFalse);
    expect(() => oldCache.addListener(() {}), throwsFlutterError);

    final after = await _openTrends(container);
    expect(after.value.headline.amount, r'-S$10.00');
    secondReady.ledger.commands.addEntry(
      Entry(
        date: DateTime.utc(2026),
        amount: Decimal.fromInt(-5),
        name: 'coffee',
        sourceID: secondReady.ledger.state.moneySources.keys.single,
        categoryID: secondReady.ledger.state.categories.keys.single,
      ),
    );
    await pumpEventQueue();

    expect(newCache.items, hasLength(2));
    expect(after.value.headline.amount, r'-S$15.00');
    await after.close();
  });
}

class _TrendsSubscriptions {
  new(ProviderContainer container)
    : _intent = container.listen(trendsIntentProvider, (_, _) {}),
      _body = container.listen(trendsViewModelProvider, (_, _) {});

  final ProviderSubscription<TrendsIntent> _intent;
  final ProviderSubscription<AsyncValue<TrendsViewState>> _body;

  TrendsReadyBody get value =>
      _body.read().requireValue.body.valueOrNull! as TrendsReadyBody;

  Future<void> close() async {
    _intent.close();
    _body.close();
    await pumpEventQueue();
  }
}

Future<_TrendsSubscriptions> _openTrends(ProviderContainer container) async {
  final subscriptions = _TrendsSubscriptions(container);
  await pumpEventQueue();
  return subscriptions;
}

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_notices_view_model.dart';

void main() {
  ProviderContainer buildContainer() {
    final container = ProviderContainer(
      overrides: [
        ledgerProvider.overrideWithValue(Ledger(state: LedgerState())),
      ],
    );
    addTearDown(container.dispose);
    container.listen(overviewNoticesProvider, (previous, next) {});
    return container;
  }

  List<OverviewNoticeKind> kinds(ProviderContainer container) => [
    for (final notice in container.read(overviewNoticesProvider)) notice.kind,
  ];

  void receive(ProviderContainer container, SaveBannerState state) =>
      container.read(saveStateProvider.notifier).receive(state);

  test('a clear save state shows no notice', () {
    final container = buildContainer();

    expect(kinds(container), isEmpty);
  });

  test('retrying shows the save notice', () {
    final container = buildContainer();

    receive(container, SaveBannerState.retrying);

    expect(kinds(container), [OverviewNoticeKind.saveRetrying]);
  });

  test('failedWillRetry still shows the save notice', () {
    final container = buildContainer();

    receive(container, SaveBannerState.failedWillRetry);

    expect(kinds(container), [OverviewNoticeKind.saveRetrying]);
  });

  test('clear removes the save notice', () {
    final container = buildContainer();
    receive(container, SaveBannerState.retrying);

    receive(container, SaveBannerState.clear);

    expect(kinds(container), isEmpty);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

import '../support/enum_labels.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('startsClear', () {
    expect(container.read(saveStateProvider), SaveBannerState.clear);
  });

  for (final state in SaveBannerState.values) {
    test('receiveSets_${saveBannerLabel(state)}', () {
      container.read(saveStateProvider.notifier).receive(state);

      expect(container.read(saveStateProvider), state);
    });
  }
}

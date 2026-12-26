import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';

import '../support/save_banner_labels.dart';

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
      container.read(saveStateProvider.notifier).value = state;

      expect(container.read(saveStateProvider), state);
      expect(container.read(saveStateProvider.notifier).value, state);
    });
  }
}

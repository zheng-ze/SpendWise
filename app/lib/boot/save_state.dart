import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/persistence/store/ledger_store.dart';

class SaveStateNotifier extends Notifier<SaveBannerState> {
  @override
  SaveBannerState build() => SaveBannerState.clear;

  void receive(SaveBannerState state) => this.state = state;
}

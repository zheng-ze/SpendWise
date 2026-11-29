import 'package:flutter/foundation.dart';

import 'package:spendwise/persistence/store/ledger_store.dart';

// MARK: - State

class BannerState extends ChangeNotifier {
  SaveBannerState _saveState = SaveBannerState.clear;

  String? get message => switch (_saveState) {
    SaveBannerState.clear => null,
    SaveBannerState.retrying => "Couldn't save changes, retrying",
    SaveBannerState.failedWillRetry =>
      "Couldn't save changes, will retry shortly",
  };

  // MARK: - Save State

  void receiveSaveState(SaveBannerState state) {
    _saveState = state;
    notifyListeners();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/banner_state.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';

void main() {
  test('startsWithNoBanner', () {
    expect(BannerState().message, isNull);
  });

  test('retryingShowsExactSaveMessage', () {
    final banner = BannerState()..receiveSaveState(SaveBannerState.retrying);
    expect(banner.message, "Couldn't save changes, retrying");
  });

  test('failedWillRetryShowsExactSaveMessage', () {
    final banner = BannerState()
      ..receiveSaveState(SaveBannerState.failedWillRetry);
    expect(banner.message, "Couldn't save changes, will retry shortly");
  });

  test('clearSaveStateShowsNoBanner', () {
    final banner = BannerState()
      ..receiveSaveState(SaveBannerState.retrying)
      ..receiveSaveState(SaveBannerState.clear);
    expect(banner.message, isNull);
  });

  test('notifiesListenersOnEveryObservableChange', () {
    final banner = BannerState();
    var notifications = 0;
    banner.addListener(() => notifications++);

    banner.receiveSaveState(SaveBannerState.retrying);
    expect(notifications, 1);

    banner.receiveSaveState(SaveBannerState.clear);
    expect(notifications, 2);
  });
}
